import Foundation
import Testing
@testable import AidesCompte
@testable import AidesBibliotheque
import AidesModele

@Suite("Écrire avec l’IA branchée (A2205)") @MainActor struct EcrivainIATests {
    let s = ServeurIA()
    func neuf() async throws -> (EcrivainIA, Bibliotheque, Protocole) {
        let (x, b) = try await ServiceIATests().service(s)
        await x.relire()
        var p = Protocole.vierge(); p.commun.titre = "Anaphylaxie"
        p.texte = "# Traiter\n" + String(repeating: "Adrénaline 0,5 mg IM dans la cuisse. ", count: 8) + "\nDeux.\nTrois.\n# Surveiller\nLe scope.\nLa pression.\nLa diurèse."
        b.enregistrer(p)
        return (EcrivainIA(b, x, attendre: { _ in }), b, b.protocole(p.id)!)
    }
    func attendre(_ e: EcrivainIA, _ id: String) async { while e.enCours(id) { await Task.yield(); try? await Task.sleep(for: .milliseconds(2)) } }
    func dit(_ t: String) -> (Int, JSON) { (200, ["ok": true, "text": .string(t), "n": 4]) }
    static let aide = #"{"version":4,"fiches":[{"title":"Choc","blocks":[{"id":"b1","kind":"do","title":"Gestes","items":["Adrénaline 0,5 mg IM"],"next":null}]}],"doutes":[{"type":"Population","texte":"L’enfant n’est pas traité","cite":""}]}"#

    @Test func uneAideSEcritPuisSeRelit() async throws {
        let (e, b, p) = try await neuf()
        s.reponses = [dit(Self.aide), dit(#"{"remarques":[{"type":"manque","cite":"Le scope.","texte":"La surveillance manque."},{"type":"ordre","cite":"inventé","texte":"x"}]}"#)]
        var S = EcrivainIA.Sources(.aide, protocole: p.id); S.consigne = "Adulte"
        let id = try await e.lancer(S).get()
        #expect(b.ecriture(id)?.etat == .ecrit && b.ecriture(id)?.titre == "Adulte")
        await attendre(e, id)
        let x = try #require(b.ecriture(id))
        #expect(x.etat == .prete && x.titre == "Choc" && x.doutes.count == 1 && x.remarques?.map(\.type) == [.manque] && x.ecartees == 1)
        #expect(x.libelle == "«\u{a0}Anaphylaxie\u{a0}»")
        #expect(s.envois.map { $0["task"].chaine } == ["aide", "revue"])
        #expect(s.envois[0]["doc"]["t"].chaine?.contains("Adrénaline 0,5 mg") == true && s.envois[0]["prompt"].chaine?.contains("Adrénaline 0,5 mg IM dans") == false)
        #expect(e.integrer(id) != nil && b.ecritures.isEmpty)
    }

    @Test func elleQuestionnePuisEcrit() async throws {
        let (e, b, p) = try await neuf()
        s.reponses = [dit(#"{"questions":[{"q":"Adulte ?","propose":"Oui"},{"q":"Lieu ?"}]}"#), dit(Self.aide), (502, .null)]
        let id = try await e.lancer(EcrivainIA.Sources(.aide, protocole: p.id)).get()
        await attendre(e, id)
        var x = try #require(b.ecriture(id))
        #expect(x.etat == .questions && x.questions.count == 2)
        x.questions[1].reponse = "SMUR"; b.poserEcriture(x)
        e.repondre(id)
        await attendre(e, id)
        x = try #require(b.ecriture(id))
        #expect(x.etat == .prete && x.remarques == nil && !x.refusRelecture.isEmpty, "une relecture manquée n'empêche pas la revue")
        let q = s.envois[1]["prompt"].chaine ?? ""
        #expect(q.contains("Ma réponse : SMUR") && q.contains("OK, ta proposition."))
    }

    @Test func lesPannes() async throws {
        let (e, b, p) = try await neuf()
        // Deux pannes de suite : un échec qu'on relance ; puis un JSON abîmé, remis en forme une fois.
        s.reponses = [(502, .null), (502, .null)]
        let id = try await e.lancer(EcrivainIA.Sources(.aide, protocole: p.id)).get()
        await attendre(e, id)
        #expect(b.ecriture(id)?.etat == .echec && b.ecriture(id)?.code == "reseau" && b.ecriture(id)?.relancable == true && s.envois.count == 2)
        s.reponses = [dit(#"{"fiches":[{"title":"Choc" "blocks""#), dit(Self.aide), dit(#"{"remarques":[]}"#)]
        e.reessayer(id)
        await attendre(e, id)
        #expect(b.ecriture(id)?.etat == .prete && b.ecriture(id)?.remarques == [])
        #expect(s.envois[3]["doc"]["t"].chaine?.contains("Choc") == true)
        // Trop long : une partie des sources est proposée, et l'échec remplacé au départ.
        s.reponses = [(422, ["ok": false, "err": "coupe"])]
        let k = try await e.lancer(EcrivainIA.Sources(.aide, protocole: p.id, depuisProtocole: true)).get()
        await attendre(e, k)
        #expect(b.ecriture(k)?.tropGrande == true)
        let S = try #require(e.partie(k))
        #expect(S.chapitre != nil && S.depuisProtocole)
        // Retirer pendant l'écriture ne laisse rien revenir.
        s.reponses = [dit(Self.aide)]
        let r = try await e.lancer(EcrivainIA.Sources(.aide, protocole: p.id), remplace: k).get()
        #expect(b.ecriture(k) == nil)
        e.retirer(r)
        try await Task.sleep(for: .milliseconds(50))
        #expect(b.ecriture(r) == nil && !e.enCours(r))
    }

    @Test func unProtocoleSEcritDApresDesFichiers() async throws {
        let (e, b, _) = try await neuf()
        s.reponses = [dit("# Reco\n\n## Traiter\nTexte.")]
        var S = EcrivainIA.Sources(.protocole)
        #expect(await e.lancer(S) == .failure(.init(message: "Les sources n’ont pas de texte à lire.")) && s.envois.isEmpty)
        S.pieces = [.init(nom: "reco.pdf", mime: "application/pdf", texte: "court", pages: 1, octets: Data("%PDF-1.4".utf8))]
        let id = try await e.lancer(S).get()
        await attendre(e, id)
        #expect(s.envois[0]["doc"]["f"].tableau?.count == 1 && s.envois.count == 1)
        let n = try #require(e.integrer(id))
        #expect(b.protocole(n)?.titre == "Reco" && b.protocole(n)?.commun.documents.count == 1)
    }

    /// A2207 : la réservation ; « déjà en cours » n'est ni une panne de réseau ni une demande payée.
    @Test func dejaEnCours() async throws {
        let (e, b, p) = try await neuf()
        s.reponses = [(409, ["ok": false, "err": "deja"])]
        let id = try await e.lancer(EcrivainIA.Sources(.aide, protocole: p.id)).get()
        #expect(b.sEcritIci(id))
        await attendre(e, id)
        let x = try #require(b.ecriture(id))
        #expect(s.envois[0]["cle"].chaine == "ecrire:" + id && s.envois.count == 1)
        #expect(x.etat == .echec && x.code == "deja" && x.relancable && !b.sEcritIci(id))
        // Le premier envoi se perd, le second le trouve encore tenu : la panne reste ce qu'on dit.
        s.reponses = [(502, .null), (409, ["ok": false, "err": "deja"])]
        e.reessayer(id)
        await attendre(e, id)
        #expect(b.ecriture(id)?.code == "reseau" && s.envois.count == 3)
        // Douze en attente : on refuse d'en commencer une autre, rien ne s'efface.
        for i in 0..<11 { b.poserEcriture(EcritureIA(etat: .prete, genre: .aide, le: Double(i), titre: "T")) }
        guard case .failure = await e.lancer(EcrivainIA.Sources(.aide, protocole: p.id)) else { Issue.record("une treizième est partie"); return }
        #expect(b.ecritures.count == 12 && s.envois.count == 3)
    }
}
