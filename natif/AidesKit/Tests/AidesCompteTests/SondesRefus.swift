import Foundation
import Testing
import AidesModele
@testable import AidesBibliotheque
@testable import AidesCompte

/// Une ligne que la base refuse (droit perdu, contrainte) ne retient pas les autres : PostgREST refuse tout l'envoi.
@Suite("Synchro · une ligne refusée ne retient pas les autres") @MainActor struct SondesRefus {
    func appareil(_ s: FauxServeur) async throws -> (Bibliotheque, Synchronisation) {
        let b = Bibliotheque(dossier: dossierNeuf()), k = Compte(transport: s, coffre: CoffreMemoire())
        try await k.verifierCode("v@exemple.fr", "12345678")
        return (b, Synchronisation(compte: k, bibliotheque: b))
    }

    @Test func annotations() async throws {
        let s = FauxServeur(); let (b, y) = try await appareil(s)
        var st = EtatAnnotations()
        for i in 0..<5 {
            var x = Annotation(id: "an\(i)", t: "pen", p: 0, c: "rouge", at: 1_800_000_000_000); x.ps = [[10, 10, 20, 20]]
            st.a[x.id] = x; st.d[x.id] = 1_800_000_000_500
        }
        b.enregistrerAnnotations(st, de: "att1")
        s.refusee = "an2"
        await y.passer()
        #expect(s.tables["pdf_annotations"]?.count == 4, "quatre tracés sur cinq partent")
        #expect(b.annotations(de: "att1").d.isEmpty, "la refusée reste ici sans se renvoyer sans fin")
        #expect(b.annotations(de: "att1").a.count == 5)
    }

    @Test func taches() async throws {
        let s = FauxServeur(); let (b, y) = try await appareil(s)
        var a = Aide.vierge(); a.commun.titre = "ACR"; b.enregistrer(a)
        let ts = (0..<3).map { ElementSuivi(ent: a.id, corps: "tâche \($0)") }
        ts.forEach(b.ajouterTache)
        s.refusee = ts[1].id
        await y.passer()
        #expect(s.tables["aid_followups"]?.count == 2, "les deux autres tâches partent")
        #expect(b.suivi.count == 3)
        #expect(b.suiviAEnvoyer.map(\.0.id) == [ts[1].id], "la refusée attend, rien n'est dit envoyé à tort")
    }

    @Test func notes() async throws {
        let s = FauxServeur(); let (b, y) = try await appareil(s)
        for i in 0..<3 { b.ecrireNote("aide\(i)", "note \(i)") }
        s.refusee = "aide1"
        await y.passer()
        #expect(s.tables["aid_notes"]?.count == 2)
        #expect(b.notesAEnvoyer.map(\.id) == ["aide1"])
    }

    /// Une tâche modifiée au-delà de 2 000 caractères, la borne de la table (`char_length(body) <= 2000`).
    @Test func tacheTropLongue() async throws {
        let s = FauxServeur(); let (b, _) = try await appareil(s)
        var a = Aide.vierge(); a.commun.titre = "ACR"; b.enregistrer(a)
        var t = ElementSuivi(ent: a.id, corps: "x"); b.ajouterTache(t)
        t.corps = String(repeating: "é", count: 2500); b.modifierTache(t)
        #expect((b.suivi.first?.corps.unicodeScalars.count ?? 0) <= 2000)
    }

    @Test func noteTropLongue() async throws {
        let s = FauxServeur(); let (b, _) = try await appareil(s)
        b.ecrireNote("aide1", String(repeating: "e\u{301}", count: 9000))
        #expect(b.notePerso("aide1").unicodeScalars.count <= 10_000)
    }

    @Test func sessions() async throws {
        let s = FauxServeur(); let (b, y) = try await appareil(s)
        let a = b.aides[0], t0 = Date(timeIntervalSince1970: 1_798_426_800)
        for i in 0..<3 {
            _ = b.demarrer(a, t: t0.addingTimeInterval(Double(i) * 1000))
            b.modifier(a) { $0.basculer(0, aide: a, t: t0.addingTimeInterval(Double(i) * 1000 + 5)) }
            b.terminer(a, t: t0.addingTimeInterval(Double(i) * 1000 + 600))
        }
        b.suivreHistorique(true)
        #expect(b.historique.count == 3)
        s.refusee = b.historique[1].id
        await y.passer()
        #expect(s.tables["sessions"]?.count == 2)
    }

    /// Une aide que le serveur refuse (quota, identifiant d'un autre compte) n'arrête pas le reste du passage.
    @Test func uneAideRefuseeNArretePasLeReste() async throws {
        let s = FauxServeur(); let (b, y) = try await appareil(s)
        await y.passer()
        s.membres = ["lib1"]; await y.passer()
        var a = Aide.vierge(); a.commun.titre = "Refusée"; a.commun.bibliotheque = "lib1"; b.enregistrer(a)
        b.ecrireNote(a.id, "ma note"); b.ajouterTache(ElementSuivi(ent: a.id, corps: "à relire"))
        s.refusee = a.id
        await y.passer()
        #expect(s.tables["aid_notes"]?.count == 0 || s.tables["aid_notes"]?.count == 1)
        #expect(s.tables["aid_followups"]?.count == 1, "la tâche part quand même")
        if case .erreur = y.etat {} else { Issue.record("le refus se dit") }
    }

    @Test func unRangementRefuseNArretePasLeReste() async throws {
        let s = FauxServeur(); let (b, y) = try await appareil(s)
        await y.passer()
        b.ajouterTache(ElementSuivi(ent: b.aides[0].id, corps: "à relire"))
        b.poserPreference("theme", .string("dark"))
        s.refusee = "personal:u1"
        await y.passer()
        #expect(s.tables["aid_followups"]?.count == 1)
    }

    /// L'aide d'un autre compte, importée avec son identifiant : la base la refuse au Perso ; elle change d'identité et part.
    @Test func identifiantDUnAutreCompte() async throws {
        let s = FauxServeur(); let (b, y) = try await appareil(s)
        await y.passer()
        var a = Aide.vierge(); a.commun.titre = "Reçue d’un collègue"; b.enregistrer(a)
        b.ecrireNote(a.id, "ma note"); b.ajouterTache(ElementSuivi(ent: a.id, corps: "à relire"))
        _ = b.basculerEpingle(a.id)
        s.refusee = a.id
        await y.passer()
        #expect(s.tables["cognitive_aids"]!.values.contains { $0["data"]["title"].chaine == "Reçue d’un collègue" })
        let n = try #require(b.aides.first { $0.commun.titre == "Reçue d’un collègue" })
        #expect(b.aides.filter { $0.commun.titre == "Reçue d’un collègue" }.count == 1)
        #expect(b.notePerso(n.id) == "ma note" && b.epingles.contains(n.id) && !b.epingles.contains(a.id))
        #expect(b.suivi.contains { $0.ent == n.id })
        if case .ok = y.etat {} else { Issue.record("le passage finit bien : \(y.etat)") }
    }

    /// Droits perdus (éditeur devenu lecteur) sur une aide modifiée ici : la modification va au Perso, l'équipe reprend sa version.
    @Test func droitsPerdus() async throws {
        let s = FauxServeur(); s.membres = ["lib1"]
        let (b, y) = try await appareil(s)
        await y.passer()
        var a = Aide.vierge(); a.commun.titre = "ACR"; a.commun.bibliotheque = "lib1"; b.enregistrer(a)
        await y.passer()
        #expect(s.tables["cognitive_aids"]?[a.id] != nil)
        var m = b.aide(a.id)!; m.commun.titre = "ACR modifiée"; m.commun.modifieLe += 10; b.enregistrer(m)
        s.role = "viewer"
        await y.passer()
        #expect(b.aide(a.id)?.commun.titre == "ACR", "la version de l'équipe revient")
        #expect(b.aides.contains { $0.commun.titre == "ACR modifiée" && $0.commun.bibliotheque == nil && $0.id != a.id }, "la mienne est au Perso")
        #expect(s.tables["cognitive_aids"]!.values.contains { $0["data"]["title"].chaine == "ACR modifiée" }, "et elle part")
    }

    /// Un réseau mort : l'envoi ne réessaie pas chaque aide l'une après l'autre, à deux minutes par essai.
    @Test func reseauMort() async throws {
        let s = FauxServeur(); let (b, y) = try await appareil(s)
        await y.passer()
        for i in 0..<30 { var a = Aide.vierge(); a.commun.titre = "A\(i)"; b.enregistrer(a) }
        s.ecritureMuette = true
        await y.passer()
        #expect(s.essaisMuets <= 6, "\(s.essaisMuets) essais de 120 s")
    }

    /// Une panne de droits générale n'est pas « l'identifiant d'un autre compte » : rien ne change d'identité.
    @Test func panneDeDroits() async throws {
        let s = FauxServeur(); let (b, y) = try await appareil(s)
        await y.passer()
        for i in 0..<3 { var a = Aide.vierge(); a.commun.titre = "A\(i)"; b.enregistrer(a) }
        let ids = Set(b.aides.map(\.id))
        s.refuseTout = true; s.approuve = false
        await y.passer(); await y.passer()
        #expect(Set(b.aides.map(\.id)) == ids)
        s.refuseTout = false; await y.passer()
        #expect(Set(s.tables["cognitive_aids"]!.keys).isSuperset(of: ids), "la panne passée, tout part")
    }

    @Test func suppressionSansDroitsAnnulee() async throws {
        let s = FauxServeur(); s.membres = ["lib1"]
        let (b, y) = try await appareil(s)
        await y.passer()
        var a = Aide.vierge(); a.commun.titre = "ACR"; a.commun.bibliotheque = "lib1"; b.enregistrer(a)
        await y.passer()
        b.supprimer([a.id]); s.role = "viewer"
        await y.passer()
        #expect(b.aide(a.id) != nil && b.aide(a.id)?.commun.supprimeLe == nil, "l'aide de l'équipe revient")
        #expect(b.aides.filter { $0.commun.titre == "ACR" }.count == 1, "pas de copie pour une suppression")
        #expect(s.tables["cognitive_aids"]![a.id]!["deleted_at"].chaine == nil)
    }

    /// Pendant une session sur l'aide, ni identité neuve ni remplacement.
    @Test func jamaisPendantUneSession() async throws {
        let s = FauxServeur(); let (b, y) = try await appareil(s)
        await y.passer()
        var a = Aide.vierge(); a.commun.titre = "Reçue"; b.enregistrer(a)
        _ = b.demarrer(b.aide(a.id)!, t: .now)
        s.refusee = a.id
        await y.passer()
        #expect(b.aide(a.id) != nil && b.session(pour: b.aide(a.id)!) != nil)
        #expect(b.changerIdentite(a.id) == nil)
    }
}
