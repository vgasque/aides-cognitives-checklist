import Foundation
import Testing
import AidesModele
@testable import AidesCompte

/// Le serveur réduit à la connexion temporaire (A2121).
final class ServeurPostes: Transport, @unchecked Sendable {
    private let verrou = NSLock()
    var reponses: [String: JSON] = [:]
    var appels: [(String, JSON)] = []
    func envoyer(_ r: Requete, a serveur: Serveur) async throws -> Reponse {
        try verrou.withLock {
            if r.chemin.hasPrefix("/auth/v1/verify") {
                return Reponse(statut: 200, corps: JSON.object(["access_token": "A", "refresh_token": "R", "expires_in": 3600,
                                                                "user": ["id": "u1", "email": "v@exemple.fr"]]).ecrire())
            }
            let n = String(r.chemin.dropFirst("/rest/v1/rpc/".count))
            appels.append((n, r.corps.flatMap(JSON.lire) ?? .null))
            guard let j = reponses[n] else { throw ErreurServeur(statut: nil, message: "réseau") }
            return Reponse(statut: 200, corps: j.ecrire())
        }
    }
}

@Suite("Connexion temporaire (A2121)") @MainActor struct ConnexionsTemporairesTests {
    nonisolated static let lien = LienPoste(id: "0f8fad5b-d9cb-469f-a165-70867728950e", secret: "Ab3_-xYz0123456789QRst")

    func vecteurs() throws -> JSON {
        let u = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("vecteurs-lien.json")
        return try #require(JSON.lire(try Data(contentsOf: u)))
    }
    func liens(_ s: ServeurPostes) async throws -> ConnexionsTemporaires {
        let k = Compte(transport: s, coffre: CoffreMemoire())
        try await k.verifierCode("v@exemple.fr", "12345678")
        return ConnexionsTemporaires(compte: k)
    }

    @Test func leCodeVisePareilQueLaPWA() throws {
        let v = try vecteurs()
        for x in v["liens"].tableau ?? [] {
            let l = LienPoste.lire(x["t"].chaine ?? "")
            #expect(l?.id == x["r"]["id"].chaine && l?.secret == x["r"]["secret"].chaine, "\(x["t"])")
        }
        let n = v["nombres"].tableau ?? []
        #expect(n.count == 6)
        for x in n {
            let l = LienPoste(id: Self.lien.id, secret: x["s"].chaine ?? "")
            #expect(Double(l.nombre) == x["n"].nombre)
            #expect(l.choix.map(Double.init) == (x["d"].tableau ?? []).compactMap(\.nombre))
        }
    }

    @Test func lesHeuresDeFinPareillesQueLaPWA() throws {
        var c = Calendar(identifier: .gregorian); c.timeZone = try #require(TimeZone(identifier: "Europe/Paris"))
        let choix = try vecteurs()["choix"].tableau ?? []
        #expect(choix.count == 210)
        for x in choix {
            let n = Date(timeIntervalSince1970: (x["now"].nombre ?? 0) / 1000), r = x["r"].tableau ?? []
            let p = FinsDeGarde.proposees(n, FinsDeGarde.normer(x["f"]), dureeMax: Int(x["h"].nombre ?? 0), calendrier: c)
            #expect(p.map { $0.quand.timeIntervalSince1970 * 1000 } == r.compactMap { $0["at"].nombre }, "\(x["now"]) \(x["f"]) \(x["h"])")
            #expect(p.map(\.parDefaut) == r.map { $0["def"] == .bool(true) })
            #expect(p.map { "dans " + FinsDeGarde.duree($0.quand.timeIntervalSince(n)) } == r.compactMap { $0["sub"].chaine })
            #expect(p.map { FinsDeGarde.enClair($0.quand, n, calendrier: c) } == r.compactMap { $0["lbl"].chaine?.lowercased() })
        }
    }

    @Test func leJourSeDitEnMots() throws {
        var c = Calendar(identifier: .gregorian); c.timeZone = try #require(TimeZone(identifier: "Europe/Paris"))
        let d = { (j: Int, h: Int) in c.date(from: DateComponents(year: 2027, month: 1, day: j, hour: h))! }
        #expect(FinsDeGarde.jour(d(1, 10), d(1, 7), calendrier: c) == "Aujourd’hui")
        #expect(FinsDeGarde.jour(d(1, 19), d(1, 7), calendrier: c) == "Ce soir")
        #expect(FinsDeGarde.jour(d(2, 10), d(1, 23), calendrier: c) == "Demain")
        #expect(FinsDeGarde.jour(d(3, 1), d(1, 23), calendrier: c) == "Après-demain")
    }

    @Test func viserPuisAccorder() async throws {
        let s = ServeurPostes(); let l = try await liens(s)
        s.reponses = ["link_peek": ["ok": true, "kind": "connect", "label": "Chrome · Windows", "age_s": 4],
                      "link_approve": ["ok": true], "get_temp_rules": ["dur": 12],
                      "link_list": .array([["id": "p1", "label": "Chrome · Windows", "since": "2027-01-01T08:00:00+00:00", "ends_at": "2027-01-01T18:30:00.123456+00:00"]])]
        guard case .demande(let d) = await l.viser(Self.lien) else { Issue.record("demande attendue"); return }
        #expect(d.nom == "Chrome · Windows" && d.secondes == 4 && !d.deverrouiller)
        #expect(await l.accorder(d, jusqua: Date(timeIntervalSince1970: 1_798_828_200)) == nil)
        #expect(s.appels.first { $0.0 == "link_approve" }?.1["p_ends_at"].chaine == "2027-01-01T18:30:00Z")
        #expect(l.appareils?.map(\.nom) == ["Chrome · Windows"])
        #expect(l.appareils?.first.map { abs($0.fin.timeIntervalSince1970 - 1_798_828_200) < 1 } == true)
        #expect(l.dureeMax == 12)
    }

    @Test func unDeverrouillageNaPasDHeureDeFin() async throws {
        let s = ServeurPostes(); let l = try await liens(s)
        s.reponses = ["link_peek": ["ok": true, "kind": "unlock", "label": "", "age_s": 1], "link_approve": ["ok": true]]
        guard case .demande(let d) = await l.viser(Self.lien) else { Issue.record("demande attendue"); return }
        #expect(d.deverrouiller && d.nom == "Appareil")
        #expect(await l.accorder(d, jusqua: .now) == nil)
        #expect(s.appels.last?.1["p_ends_at"] == .null)
    }

    @Test func unRefusSeDit() async throws {
        let s = ServeurPostes(); let l = try await liens(s)
        s.reponses = ["link_peek": ["ok": false, "err": "expired"]]
        guard case .refus(let m) = await l.viser(Self.lien) else { Issue.record("refus attendu"); return }
        #expect(m.hasPrefix("Ce code a expiré"))
        s.reponses = [:]   // hors ligne
        guard case .refus(let h) = await l.viser(Self.lien) else { Issue.record("refus attendu"); return }
        #expect(h.contains("Vérifiez la connexion"))
        await l.charger()
        #expect(l.appareils == nil && l.indisponible)
        let d = DemandePoste(lien: Self.lien, nom: "x", secondes: 0, deverrouiller: false)
        s.reponses = ["link_approve": ["ok": false, "err": "too_many"]]
        #expect(await l.accorder(d, jusqua: .now)?.hasPrefix("Cinq appareils") == true)
    }
}
