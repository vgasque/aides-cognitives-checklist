import Foundation
import Testing
@testable import AidesCompte
@testable import AidesBibliotheque
import AidesModele

/// La fonction `ia` et `ia_me`, joués en mémoire.
final class ServeurIA: Transport, @unchecked Sendable {
    private let verrou = NSLock()
    var moi: JSON = ["ok": true, "keys": [["provider": "claude", "model": "m-1", "hint": "WXYZ", "active": true]], "used": 3, "max": 60, "auto": 1,
                     "days": [["d": "2026-12-31", "n": 4, "a": 1, "ti": 1200, "tw": 300]], "sert": ["provider": "claude", "model": "m-1", "src": "perso"]]
    var reponses: [(Int, JSON)] = []
    var panne: ErreurServeur?
    var envois: [JSON] = [], rpcs: [String] = []
    func envoyer(_ r: Requete, a serveur: Serveur) async throws -> Reponse {
        try verrou.withLock {
            func rep(_ s: Int, _ j: JSON) -> Reponse { Reponse(statut: s, corps: j.ecrire()) }
            if r.chemin.hasPrefix("/auth/v1/") {
                return rep(200, ["access_token": "A", "refresh_token": "R", "expires_in": 3600, "user": ["id": "u1", "email": "v@exemple.fr"]])
            }
            if r.chemin.hasPrefix("/rest/v1/rpc/") { rpcs.append(String(r.chemin.dropFirst(13))); return rep(200, moi) }
            if r.chemin == "/functions/v1/ia" {
                envois.append(r.corps.flatMap(JSON.lire) ?? .null)
                if let panne { throw panne }
                let x = reponses.isEmpty ? (404, JSON.null) : reponses.removeFirst()
                return rep(x.0, x.1)
            }
            return rep(200, [])
        }
    }
}

@Suite("L'IA branchée (A2203)") @MainActor struct ServiceIATests {
    func service(_ s: ServeurIA) async throws -> (ServiceIA, Bibliotheque) {
        let c = Compte(transport: s, coffre: CoffreMemoire())
        try await c.verifierCode("v@exemple.fr", "12345678")
        let b = Bibliotheque(dossier: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
        b.reglerIA { $0.active = true; $0.taches = Set(IA.Tache.allCases) }
        return (ServiceIA(c, b, attendre: { _ in }), b)
    }
    func code<T>(_ r: Result<T, RefusIA>) -> String? { if case .failure(let e) = r { e.code } else { nil } }

    @Test func ceQuiSertEstDitParLeServeur() async throws {
        let s = ServeurIA(), (x, b) = try await service(s)
        #expect(!x.branchee)
        #expect(await x.relire())
        #expect(x.branchee && b.ia.cle == CleIA(f: .claude, modele: "m-1", fin: "WXYZ") && x.faites == 3 && x.office == 1)
        #expect(x.jours == [.init(jour: "2026-12-31", n: 4, envoye: 1200, recu: 300)])
        #expect(x.peut(.relire))
        // L'établissement fournit la clé, et borne les réglages.
        s.moi = ["ok": true, "keys": [], "used": 0, "max": 15, "auto": 0, "sert": ["provider": "mistral", "model": "x", "src": "etab"],
                 "etab": ["niv": "lim", "cap": 30, "perso": false, "four": [], "key": ["provider": "mistral", "model": "x"]]]
        b.reglerIA { $0.poser(.soutenu) }
        await x.relire()
        #expect(b.ia.cleEtablissement && b.ia.cle?.f == .mistral && b.ia.plafond == 15 && !b.ia.office)
        #expect(x.motsCle == "la clé de votre établissement")
        // Plus rien de branché ; puis un serveur muet laisse ce qui était su.
        s.moi = ["ok": true, "keys": [], "sert": .null]
        await x.relire()
        #expect(!x.branchee && x.office == nil)
        s.moi = ["ok": false]
        #expect(await x.relire() == false && x.etat == .refuse)
    }

    @Test func uneDemande() async throws {
        let s = ServeurIA(), (x, b) = try await service(s)
        s.reponses = [(200, ["ok": true, "text": "{}", "n": 4, "abs": "Un résumé."])]
        let r = await x.demander(DemandeIA(.lire, prompt: "P", bibliotheque: "lib1", pmid: "123"))
        #expect(try r.get() == ReponseIA(texte: "{}", resume: "Un résumé.") && x.faites == 4)
        let e = try #require(s.envois.first)
        #expect(e == ["a": "ask", "task": "lire", "prompt": "P", "provider": "claude", "model": "m-1", "cap": .number(Double(b.ia.plafond)), "pmid": "123", "lib": "lib1"])

        // Un article joint : son texte, et le PDF chez qui le lit.
        s.reponses = [(200, ["ok": true, "text": "{}", "art": true, "pdf": true]), (200, ["ok": true, "text": "{}"])]
        let A = DemandeIA.Article(texte: "T", nom: "a.pdf", pdf: Data([1, 2, 3]))
        #expect(try await x.demander(DemandeIA(.lire, prompt: "P", article: A)).get().pdf)
        #expect(s.envois.last?["doc"] == ["t": "T", "pdf": "AQID"])
        #expect(code(await x.demander(DemandeIA(.lire, prompt: "P", article: A))) == "art", "un serveur d'avant n'a pas lu l'article")
        s.reponses = [(200, ["ok": true, "text": "{}", "abs": " "])]
        #expect(code(await x.demander(DemandeIA(.lire, prompt: "P", pmid: "1"))) == "resume")
    }

    @Test func lesRefusSeDisent() async throws {
        let s = ServeurIA(), (x, b) = try await service(s)
        await x.relire()
        let d = DemandeIA(.quiz, prompt: "P")
        s.reponses = [(429, ["ok": false, "err": "plafond", "max": 30]), (409, ["ok": false, "err": "change"]), (404, .null), (502, .null)]
        let p = await x.demander(d)
        #expect(p == .failure(RefusIA("plafond", max: 30)))
        let n = s.rpcs.count
        #expect(code(await x.demander(d)) == "change" && s.rpcs.count == n + 1, "ce qui sert est relu")
        #expect(code(await x.demander(d)) == "config")
        #expect(code(await x.demander(d)) == "reseau")
        s.panne = ErreurServeur(statut: nil, message: "x", horsDelai: true)
        #expect(code(await x.demander(d)) == "delai")
        s.panne = nil
        // Le plafond choisi se tient avant d'envoyer, après avoir relu le compte du jour.
        s.moi = ["ok": true, "keys": [["p": "claude", "m": "m-1", "h": "WXYZ", "a": true]], "used": 60, "max": 60]
        await x.relire()
        let e = s.envois.count
        #expect(code(await x.demander(d)) == "plafond" && s.envois.count == e, "rien ne part")
        #expect(b.ia.plafond <= 60)
    }

    @Test func uneBibliothequeFermeeNePartPas() async throws {
        let s = ServeurIA(), (x, b) = try await service(s)
        await x.relire()
        b.envoi.partagees = [BibliothequePartagee(id: "lib1", nom: "SMUR", role: .editeur, sansIA: true)]
        #expect(code(await x.demander(DemandeIA(.cas, prompt: "P", bibliotheque: "lib1"))) == "bibliotheque" && s.envois.isEmpty)
    }

    @Test func laLectureDOffice() async throws {
        let s = ServeurIA(), (x, b) = try await service(s)
        s.moi = ["ok": true, "keys": [["p": "claude", "m": "m-1", "h": "WXYZ", "a": true]], "used": 0, "max": 60, "auto": 0]
        var p = Protocole.vierge(); p.commun.titre = "Hyperkaliémie"; p.commun.statut = .validee; p.texte = "# Traiter\n\nGluconate de calcium en première intention."
        b.enregistrer(p)
        b.reglerVeille { v in
            v.active = true; v.reglages[p.id] = .aLaMain(["hyperkalemia"])
            var t = EtatVeille.Trouve()
            for (i, r) in [RangVeille.reco, .meta, .essai, .reste].enumerated() {
                v.parutions["pm:\(i + 1)"] = Parution(titre: "Étude \(i)", revue: "BMJ", date: "2999-10", rang: r); t.ids.append("pm:\(i + 1)")
            }
            v.trouves[p.id] = t
        }
        b.reglerIA { $0.poser(.normal) }
        await x.relire()
        #expect(x.aLireDOffice.count == 3, "jamais « le reste »")
        let ok: JSON = ["ok": true, "n": 1, "a": 1, "abs": "Calcium gluconate remains the first-line treatment.",
                        "text": #"{"acces":"resume","niveau":"reco","points":[{"cite":"Gluconate de calcium en première intention.","effet":"confirme","src":"Calcium gluconate remains the first-line treatment.","note":""}],"absents":[]}"#]
        s.reponses = [(200, ok), (500, ["ok": false, "err": "fournisseur"]), (200, ok)]
        await x.lireDOffice()
        #expect(s.envois.count == 2, "un refus arrête la série")
        #expect(s.envois.first?["auto"] == 5 && s.envois.first?["task"] == "lire")
        #expect(b.veille.marques["pm:1"]?.lueParIA == .confirme && b.veille.lectures["pm:1"]?.lecture.points.count == 1)
        #expect(b.veille.marques["pm:1"]?.s == .rien && b.calculVeille.liste(.lire).contains { $0.id == "pm:1" }, "elle ne marque rien « lu »")
        #expect(x.officeFaites == 1 && x.aLireDOffice.count == 2)
        // Éteinte, elle ne demande rien.
        b.reglerIA { $0.office = false }
        await x.lireDOffice()
        #expect(s.envois.count == 2)
    }

    @Test func lesTermesDUnPerimetre() async throws {
        let s = ServeurIA(), (x, b) = try await service(s)
        await x.relire()
        var p = Protocole.vierge(); p.commun.titre = "Urgences vasculaires"; b.enregistrer(p)
        let e = try #require(b.elementDeVeille(p.id))
        s.reponses = [(200, ["ok": true, "text": #"{"t":["Aortic Dissection",""]}"#]), (200, ["ok": true, "text": #"{"t":["A"]}"#])]
        #expect(await x.termes(e, ["Dissection", "Rien"]) == ["Aortic Dissection", ""])
        #expect(await x.termes(e, ["Dissection", "Rien"]) == nil, "autant de noms que de sujets")
        b.reglerIA { $0.taches.remove(.lire) }
        #expect(!x.peutTermes(e))
    }

    @Test func laCle() async throws {
        let s = ServeurIA(), (x, _) = try await service(s)
        #expect(!ServiceIA.cleValide("court") && !ServiceIA.cleValide("une clé avec des espaces") && ServiceIA.cleValide("sk-0123456789abcdef"))
        s.reponses = [(200, ["ok": true, "models": ["m-1", "m-2", "bad model"]])]
        #expect(try await x.brancher(.claude, cle: "sk-0123456789abcdef").get() == ["m-1", "m-2"])
        #expect(x.branchee && s.envois.last?["a"] == "key")
        #expect(await x.choisir(.claude, modele: "m-2") && s.rpcs.contains("ia_use"))
        #expect(await x.retirer(.claude) && s.rpcs.contains("ia_forget"))
    }
}
