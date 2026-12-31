import Foundation
import Testing
import AidesModele
@testable import AidesCompte
import AidesMoteur
import AidesBibliotheque

/// Un faux serveur d'administration : les RPC d'`admLoad` et des gestes d'`admBind`, rien d'autre.
final class FauxAdmin: Transport, @unchecked Sendable {
    private let verrou = NSLock()
    var comptes: [JSON] = [
        ["user_id": "a1", "email": "chef@exemple.fr", "status": "approved", "is_admin": true, "can_create": true, "libraries": 2, "created_at": "2026-01-01"],
        ["user_id": "p2", "email": "neuf@exemple.fr", "status": "pending", "is_admin": false, "can_create": false, "libraries": 0, "created_at": "2026-12-02"],
        ["user_id": "p1", "email": "ancien@exemple.fr", "status": "pending", "is_admin": false, "can_create": false, "libraries": 0, "created_at": "2026-11-30"],
        ["user_id": "bad id!", "email": "x", "status": "approved"],
    ]
    var demandes: [JSON] = [["id": "d1", "email": "neuf@exemple.fr", "name": "SMUR", "invitees": ["a@b.fr", "c@d.fr"], "role": "editor", "created_at": "2026-12-01"]]
    var validation = true
    var refusStatut = false
    var appels: [String] = []

    func envoyer(_ r: Requete, a serveur: Serveur) async throws -> Reponse { verrou.withLock { traiter(r) } }

    private func traiter(_ r: Requete) -> Reponse {
        let corps = r.corps.flatMap(JSON.lire) ?? .null
        func rep(_ j: JSON, _ s: Int = 200) -> Reponse { Reponse(statut: s, corps: j.ecrire()) }
        if r.chemin.hasPrefix("/auth/v1/verify") {
            return rep(["access_token": "J", "refresh_token": "R", "expires_in": 3600, "user": ["id": "a1", "email": "chef@exemple.fr"]])
        }
        guard r.chemin.hasPrefix("/rest/v1/rpc/") else { return rep([]) }
        let n = String(r.chemin.dropFirst(13)); appels.append(n)
        switch n {
        case "list_accounts": return rep(.array(comptes))
        case "list_library_requests": return rep(.array(demandes))
        case "list_all_libraries": return rep([["id": "L1", "name": "Urgences", "creator": "chef@exemple.fr", "members": 3, "admins": 1, "aids": 4, "protocols": 2]])
        case "get_approval_required": return rep(.bool(validation))
        case "get_instance_stats":
            return rep(["users": 3, "pending": 2, "libraries": 1, "fiches_perso": 2, "fiches_shared": 4, "protocols": 2,
                        "storage_bytes": 1000, "attachments_bytes": 900, "images_bytes": 300, "videos_bytes": 5000])
        case "set_user_status":
            if refusStatut { return rep(["message": "not allowed"], 400) }
            let id = corps["p_user"].chaine, st = corps["p_status"]
            comptes = comptes.map { c in
                guard c["user_id"].chaine == id, var o = c.objet else { return c }
                o["status"] = st; return .object(o)
            }
            return rep(.null)
        case "decide_library_request":
            demandes.removeAll { $0["id"].chaine == corps["p_id"].chaine }
            return rep(corps["p_ok"] == .bool(true) ? ["status": "created", "not_invited": 1] : ["status": "rejected"])
        case "set_approval_required": validation = corps["p_value"] == .bool(true); return rep(.null)
        default: return rep(.null)
        }
    }
}

@MainActor
struct AdministrationTests {
    func pret() async throws -> (FauxAdmin, Administration) {
        let s = FauxAdmin(), k = Compte(transport: s, coffre: CoffreMemoire())
        try await k.verifierCode("chef@exemple.fr", "12345678")
        let a = Administration(compte: k)
        await a.charger()
        return (s, a)
    }

    /// Troisième audit (A2084) : les gestes que rien n'exécutait. Chacun appelle SA fonction, et un refus se dit.
    @Test func chaqueGesteAppelleSaFonction() async throws {
        let (s, a) = try await pret()
        let c = a.comptes!.first { $0.id == "p1" }!
        func appel(_ n: String, _ g: () async -> Administration.Issue) async {
            s.appels = []
            let r = await g()
            #expect(s.appels.first == n, "\(n) : \(s.appels)")
            guard case .fait(let m) = r else { Issue.record("\(n) : \(r)"); return }
            #expect(!m.isEmpty)
        }
        await appel("delete_rejected_user") { await a.supprimer(c) }
        await appel("set_library_creator") { await a.poserCreateur(c, true) }
        await appel("set_library_creator") { await a.poserCreateur(c, false) }
        for m in ModeCreation.allCases { await appel("set_library_creation") { await a.poserModeCreation(m) } }
        for k in Quotas.Cle.allCases { await appel("set_quotas") { await a.poserQuota(k, 50) }; #expect(!Quotas.libelle(k).nom.isEmpty) }
        await appel("set_quotas") { await a.poserCorbeille(30) }
        s.appels = []
        #expect(await a.poserCorbeille(0) == .refus("Entre 1 et 365 jours."))
        #expect(await a.poserCorbeille(366) == .refus("Entre 1 et 365 jours."))
        #expect(await a.supprimerOrphelins(["x"]) == .refus("Aucun fichier à supprimer."))
        #expect(s.appels.isEmpty, "un refus d'ici n'appelle rien")
    }

    @Test func laFileDitLesPlusAnciennesDabordEtEcarteLesIdsDouteux() async throws {
        let (_, a) = try await pret()
        #expect(a.comptes?.count == 3, "l'id douteux est écarté")
        #expect(a.aExaminer.map(\.id) == ["p1", "p2"])
        #expect(a.demandes?.first?.invites == 2)
        #expect(a.comptes?.first { $0.id == "a1" }?.categorie(validationExigee: true) == .administrateur)
    }

    @Test func lEtatDetailleLesFichiersSansDepasserLeTotal() async throws {
        let (_, a) = try await pret()
        let e = try #require(a.etat)
        #expect(e.aides == 6 && e.images == 300 && e.videos == 600 && e.pdf == 0 && e.total == 1900)
    }

    @Test func approuverRelitEtSansValidationLaFileSeVide() async throws {
        let (s, a) = try await pret()
        let c = try #require(a.aExaminer.first)
        #expect(await a.poserStatut(c, "approved") == .fait("Compte approuvé."))
        #expect(a.aExaminer.map(\.id) == ["p2"])
        #expect(await a.poserValidation(false) == .fait("Les nouveaux comptes sont acceptés sans validation."))
        #expect(a.aExaminer.isEmpty && !s.validation)
        #expect(a.comptes?.first { $0.id == "p2" }?.categorie(validationExigee: false) == .approuve)
    }

    @Test func unRefusDuServeurSeDitEtRienNeChange() async throws {
        let (s, a) = try await pret()
        s.refusStatut = true
        let c = try #require(a.aExaminer.first)
        guard case .refus = await a.poserStatut(c, "approved") else { Issue.record("refus attendu"); return }
        #expect(a.aExaminer.count == 2)
        #expect(await a.poserStatut(c, "admin") == .refus("Statut inconnu."), "aucun autre statut ne part")
    }

    @Test func creerUneBibliothequeDitLesInvitesNonAjoutes() async throws {
        let (_, a) = try await pret()
        let d = try #require(a.demandes?.first)
        #expect(await a.decider(d, creer: true) == .fait("Bibliothèque créée · 1 invité non ajouté (compte absent ou en attente)."))
        #expect(a.demandes?.isEmpty == true)
    }
}

/// Règles et stockage d'Administration (A2022) : les lectures de `quotaClamp`, `trashDaysNorm`, `admOrphNorm`.
@Suite struct ReglesAdministrationTests {
    @Test func lesQuotasSontBornesEtArrondis() {
        #expect(Quotas.borne(4) == Quotas.min)
        #expect(Quotas.borne(5_000_000) == Quotas.max)
        #expect(Quotas.borne(149.6) == 150)
        #expect(Quotas.borne(.nan) == nil)
        #expect(Quotas.borne(nil) == nil)
        let q = Quotas.lus(["aids": 300, "protocols": "x", "docs": 2])
        #expect(q[.aides] == 300)
        #expect(q[.protocoles] == 2000)   // pas un nombre : le défaut
        #expect(q[.documents] == Quotas.min)
        #expect(q[.sessions] == 5000)
        let u = Quotas.usage(["aids": 12, "sessions": -3])
        #expect(u[.aides] == 12)
        #expect(u[.sessions] == 0)
        #expect(u[.protocoles] == 0)      // l'usage absent vaut 0, jamais le défaut d'un quota
    }

    @Test func laCorbeilleVaDe1A365Jours() {
        #expect(DureeCorbeille.lue(14) == 14)
        #expect(DureeCorbeille.lue("90") == 90)
        #expect(DureeCorbeille.lue(0) == DureeCorbeille.defaut)
        #expect(DureeCorbeille.lue(400) == DureeCorbeille.defaut)
        #expect(DureeCorbeille.lue(2.5) == DureeCorbeille.defaut)
        #expect(DureeCorbeille.lue(.null) == nil)
    }

    @Test func unFichierSansElementSeLitEtSeDitSansIdentifiant() {
        let L = FichierOrphelin.lus([
            ["name": "l/lib1/doc.pdf", "size_bytes": 2048, "created_at": "2026-12-01T10:00:00Z"],
            ["name": "u/moi/v.mp4", "size_bytes": 10, "created_at": "2026-12-28T10:00:00.000Z"],
            ["name": "u/autre/i.webp", "size_bytes": -1],
            ["name": "../etc/passwd", "size_bytes": 1],
            ["name": "u/x/fichier.exe"],
        ])
        #expect(L.map(\.chemin) == ["l/lib1/doc.pdf", "u/moi/v.mp4", "u/autre/i.webp"])
        #expect(L[2].taille == 0)
        let now = ISO8601DateFormatter().date(from: "2026-12-29T10:00:00Z")!
        #expect(L[0].mur(now))
        #expect(!L[1].mur(now))           // moins de 7 jours : un appareil peut encore envoyer son élément
        #expect(!L[2].mur(now))           // date inconnue : jamais supprimable
        let bibs = [BibliothequeAdmin(id: "lib1", nom: "SMUR", createur: "", membres: 3, admins: 1, aides: 0, protocoles: 0)]
        #expect(L[0].dit(bibliotheques: bibs, comptes: [], moi: "moi") == ("Document PDF", "Bibliothèque « SMUR »"))
        #expect(L[1].dit(bibliotheques: [], comptes: [], moi: "moi") == ("Vidéo", "Votre espace Perso"))
        #expect(L[2].dit(bibliotheques: [], comptes: [], moi: "moi") == ("Image", "Compte supprimé"))
    }

    /// Les dates de Postgres telles qu'il les écrit : six décimales, moins quand elles finissent par zéro, aucune à la
    /// seconde juste, le fuseau en « +00:00 » (A2085). Mal lues, un code de partage paraîtrait périmé dès l'ouverture.
    @Test(arguments: [("2026-12-31T13:11:47.246123+00:00", 246.0), ("2026-12-31T13:11:47.24612+00:00", 246), ("2026-12-31T13:11:47.2+00:00", 200),
                      ("2026-12-31T13:11:47+00:00", 0)])
    func lesDatesDePostgresSeLisent(_ d: (texte: String, ms: Double)) throws {
        let base = 1_798_722_707_000.0
        #expect(abs(Partage.heure(.string(d.texte)) - base - d.ms) <= 1)
        let f = try #require(FichierOrphelin.lus([["name": "u/moi/a.pdf", "created_at": .string(d.texte)]]).first?.depose)
        #expect(abs(f.timeIntervalSince1970 * 1000 - base - d.ms) <= 1)
    }

    @Test func chaqueModeDitSonEffet() {
        #expect(ModeCreation(rawValue: "creators") == .createurs)
        #expect(Set(ModeCreation.allCases.map(\.effet)).count == 3)
    }
}

/// La famille `Int(1e300)` fermée (relecture de fc5bec6) : aucun nombre reçu n'arrête l'app.
@Suite struct NombresDemesuresTests {
    @Test func aucuneLectureNeSArreteSurUnNombreDemesure() {
        #expect(GardeFous.entierSur(1e300) == Int(1e15))
        #expect(GardeFous.entierSur(-1e300) == -Int(1e15))
        #expect(GardeFous.entierSur(.nan) == 0)
        #expect(GardeFous.entierSur(.infinity) == 0)
        #expect(GardeFous.entierSur(-2.7) == -2)
        #expect(Quotas.borne(1e300) == Quotas.max)
        #expect(Quotas.lus(["aids": 1e300])[.aides] == Quotas.max)
        #expect(Quotas.usage(["aids": 1e300])[.aides] == Int(1e15))
        #expect(DureeCorbeille.lue(1e300) == DureeCorbeille.defaut)
        #expect(FichierOrphelin.lus([["name": "u/a/b.pdf", "size_bytes": 1e300]]).first?.taille == Int(1e15))
        #expect(Horodatage.iso(1e300).isEmpty == false)
    }
}
