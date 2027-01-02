import Foundation
import Testing
import AidesModele
@testable import AidesBibliotheque
@testable import AidesCompte

// MARK: - Un faux serveur Supabase (auth + PostgREST), assez fidèle pour la synchro

final class FauxServeur: Transport, @unchecked Sendable {
    private let verrou = NSLock()
    /// Le stockage refuse tout envoi (413), pour la sonde d'un fichier refusé.
    var refusPOST = false
    /// L'identifiant d'une ligne que la base refuse : comme PostgREST, tout l'envoi qui la contient est refusé.
    var refusee: String?
    /// Un réseau mort à l'écriture : ces envois lèvent sans statut, comme un délai dépassé.
    var ecritureMuette = false
    var essaisMuets = 0
    /// Le prochain envoi de protocoles arrive, sa réponse se perd.
    var postPerdu = false
    /// `now()` du serveur : une date plus tardive y est ramenée (`clamp_updated_at`).
    var maintenant = Double.infinity
    var role = "editor"
    /// `src_garde` et `stamp_updated_by` (A1588) : une source absente est remise, la date avance d'une milliseconde.
    var garde = false
    var refuseProvenances = false
    private func garder(_ n: [String: JSON], _ v: JSON?) -> [String: JSON] {
        guard garde, var d = n["data"]?.objet else { return n }
        let vd = v?["data"] ?? .null
        var remis = false, n = n
        d["updatedBy"] = "v@exemple.fr"
        func remettre(_ o: inout [String: JSON], _ k: String, _ vieux: JSON) {
            if o[k] == [] { o[k] = nil } else if (o[k] ?? .null) == .null, !(vieux.tableau ?? []).isEmpty { o[k] = vieux; remis = true }
        }
        if d["body"] != nil { remettre(&d, "lines", vd["lines"]) }
        for k in ["items", "blocks", "timers", "counters"] {
            guard let l = d[k]?.tableau else { continue }
            d[k] = .array(l.map { x in
                guard var o = x.objet else { return x }
                remettre(&o, "src", vd[k].tableau?.first { $0["id"] == x["id"] }?["src"] ?? .null)
                return .object(o)
            })
        }
        n["data"] = .object(d)
        if remis, let u = Horodatage.ms(n["updated_at"]?.chaine ?? "") { n["updated_at"] = .string(Horodatage.iso(u + 1)) }
        return n
    }
    var refuseTout = false
    /// Un serveur d'avant A2221 : il ne connaît pas ces clés de `user_state`.
    var clesInconnues: Set<String> = []
    var approuve = true
    var listes = 0
    var joursCorbeille: Int?
    var tables: [String: [String: JSON]] = ["cognitive_aids": [:], "protocols": [:], "category_sets": [:], "aid_followups": [:], "user_state": [:], "aid_notes": [:], "pdf_annotations": [:], "sessions": [:], "veille_lu": [:], "ia_textes": [:]]
    var appels: [String] = []
    var horloge: Double = 1_800_000_000_000
    var rafraichissements = 0
    var refusRafraichir = false
    var horsLigne = false
    var jetonValide = "A1"
    var statut = "approved"
    var stockage: [String: Data] = [:]
    var invitationsEnAttente: [String] = []
    var rejointes: [String] = []
    /// La liste légère (`order=id.asc`) des aides remplacée par ce corps (un portail Wi-Fi, un proxy).
    var listeAides: Data?
    /// Joué après la lecture de la liste légère des aides (ou d'une requête dont le chemin contient `apresMotif`), avant
    /// que la réponse n'arrive : un autre compte se connecte pendant la lecture.
    var apresListe: (@Sendable () async -> Void)?
    var apresMotif = ""
    /// Le prochain envoi sous condition échoue sans réponse nette (A2116), puis ce qui suit se joue.
    enum Panne { case perdue, coupee, erreur500 }
    var pannePATCH: Panne?
    var apresPanne: (@Sendable () async -> Void)?
    var uid = "u1"
    var membres: [String] = []

    func sous<T>(_ f: () -> T) -> T { verrou.lock(); defer { verrou.unlock() }; return f() }

    func envoyer(_ r: Requete, a serveur: Serveur) async throws -> Reponse {
        if sous({ horsLigne }) { sous { essaisMuets += 1 }; throw ErreurServeur(statut: nil, message: "hors ligne") }
        if ["POST", "PATCH"].contains(r.methode), !r.chemin.contains("/rpc/"), !r.chemin.contains("/auth/"), !r.chemin.contains("/list/"), sous({ ecritureMuette }) {
            sous { essaisMuets += 1; horsLigne = true }
            throw ErreurServeur(statut: nil, message: "délai dépassé")
        }
        if r.chemin.hasPrefix("/auth/v1/token") { try await Task.sleep(for: .milliseconds(20)) }
        let (estListe, forcee, apres, motif) = sous { (r.chemin.hasPrefix("/rest/v1/cognitive_aids?") && r.chemin.contains("order=id.asc"), listeAides, apresListe, apresMotif) }
        if estListe, let forcee { return Reponse(statut: 200, corps: forcee) }
        if r.methode == "PATCH", let p = sous({ let p = pannePATCH; pannePATCH = nil; return p }) {
            if p == .perdue { _ = sous { traiter(r) } }
            let f = sous { let f = apresPanne; apresPanne = nil; return f }
            await f?()
            throw ErreurServeur(statut: p == .erreur500 ? 500 : nil, message: "panne")
        }
        let rep = sous { traiter(r) }
        if ["POST", "PATCH"].contains(r.methode), r.chemin.hasPrefix("/rest/v1/protocols"), sous({ postPerdu }) { sous { postPerdu = false; horsLigne = true }; throw ErreurServeur(statut: nil, message: "réponse perdue") }
        if motif.isEmpty ? estListe : r.chemin.contains(motif), let apres { await apres() }
        return rep
    }

    private func rep(_ j: JSON, _ s: Int = 200) -> Reponse { Reponse(statut: s, corps: j.ecrire()) }

    private func session(_ jeton: String) -> JSON {
        ["access_token": .string(jeton), "refresh_token": .string("R-" + jeton), "expires_in": 3600,
         "user": ["id": .string(uid), "email": "v@exemple.fr"]]
    }

    private func traiter(_ r: Requete) -> Reponse {
        appels.append(r.methode + " " + r.chemin)
        let corps = r.corps.flatMap(JSON.lire) ?? .null
        let (chemin, q) = Self.decouper(r.chemin)
        switch chemin {
        case "/auth/v1/otp": return rep([:])
        case "/auth/v1/verify":
            return corps["token"].chaine == "12345678" ? rep(session(jetonValide)) : rep(["msg": "Token has expired or is invalid"], 403)
        case "/auth/v1/token":
            rafraichissements += 1
            if refusRafraichir { return rep(["error": "invalid_grant"], 400) }
            jetonValide = "A\(rafraichissements + 1)"
            return rep(session(jetonValide))
        case "/auth/v1/logout": return rep([:], 204)
        default: break
        }
        guard r.entetes["Authorization"] == "Bearer " + jetonValide else { return rep(["message": "JWT expired"], 401) }
        if chemin.hasPrefix("/rest/v1/rpc/") {
            switch chemin.dropFirst(13) {
            case "my_status": return rep(.string(statut))
            case "is_app_admin": return rep(false)
            case "is_approved": return rep(.bool(approuve))
            case "get_quotas": return rep(joursCorbeille.map { ["trash": .number(Double($0))] } ?? [:])
            case "my_invitations": return rep(.array(invitationsEnAttente.map { ["library_id": .string($0), "name": "Équipe SMUR", "role": "editor"] }))
            case "answer_invitation":
                let lib = corps["p_library"].chaine ?? ""
                guard invitationsEnAttente.contains(lib) else { return rep("not_found") }
                invitationsEnAttente.removeAll { $0 == lib }
                if corps["p_accept"] == .bool(true) { rejointes.append(lib) }
                return rep("ok")
            default: return rep([])
            }
        }
        if chemin == "/storage/v1/object/list/attachments" {
            let pre = (corps["prefix"].chaine ?? "") + "/"
            let noms = stockage.keys.filter { $0.hasPrefix(pre) }.map { String($0.dropFirst(pre.count)) }.filter { !$0.contains("/") }.sorted()
            listes += 1
            return rep(.array(noms.map { ["name": .string($0)] }))
        }
        if chemin.hasPrefix("/storage/v1/object/attachments/") {
            let p = String(chemin.dropFirst(31))
            if r.methode == "POST" {
                if refusPOST { return rep(["message": "Payload too large"], 413) }
                stockage[p] = r.corps ?? Data(); return rep([:])
            }
            return stockage[p].map { Reponse(statut: 200, corps: $0) } ?? rep(["message": "not found"], 400)
        }
        let table = String(chemin.dropFirst(9))
        if table == "memberships" { return rep(.array(membres.map { ["role": .string(role), "library_id": .string($0), "libraries": ["id": .string($0), "name": "Équipe", "ai_ok": true]] })) }
        guard tables[table] != nil else { return rep(["message": "table"], 404) }
        if r.methode == "POST" {
            if refuseTout, table == "cognitive_aids" { return rep(["message": "permission denied"], 403) }
            if let n = refusee, (corps.tableau ?? []).contains(where: { ($0["id"].chaine ?? $0["fiche_id"].chaine ?? $0["scope_key"].chaine) == n }) {
                return rep(["message": "new row violates row-level security policy"], 403)
            }
            if table == "user_state", (corps.tableau ?? []).contains(where: { clesInconnues.contains($0["k"].chaine ?? "") }) { return rep(["message": "check"], 400) }
            if table == "ia_textes" {   // le garde du serveur : rien après un `fin`, rien qui ne soit plus récent
                var ok: [JSON] = []
                for l in corps.tableau ?? [] {
                    let id = l["id"].chaine!, v = tables[table]![id]?["data"]
                    if let v, v["fin"] == 1 || (l["data"]["fin"] != 1 && l["data"]["m"].nombre! <= v["m"].nombre!) { continue }
                    horloge += 1000
                    tables[table]![id] = ["id": .string(id), "data": l["data"], "updated_at": .string(Horodatage.iso(horloge))]; ok.append(["id": .string(id)])
                }
                return rep(.array(ok), 201)
            }
            for l in corps.tableau ?? [] {
                guard let id = l["pub"].chaine.map({ (l["library_id"].chaine ?? "") + "|" + $0 }) ?? l["id"].chaine ?? l["scope_key"].chaine ?? l["k"].chaine.map({ "u1:" + $0 }) ?? l["fiche_id"].chaine else { continue }
                var o = l.objet ?? [:]
                horloge += 1000
                o["updated_at"] = l["updated_at"] == .null || l["updated_at"].chaine == nil ? .string(Horodatage.iso(horloge)) : l["updated_at"]   // le client fait foi (la PWA aussi), sinon now()
                if let u = Horodatage.ms(o["updated_at"]?.chaine ?? ""), u > maintenant { o["updated_at"] = .string(Horodatage.iso(maintenant)) }
                // `clamp_updated_at` : une ligne réécrite avance toujours, sinon les autres appareils ne la tireraient jamais.
                if let v = Horodatage.ms(tables[table]![id]?["updated_at"].chaine ?? ""), let u = Horodatage.ms(o["updated_at"]?.chaine ?? ""), u <= v {
                    o["updated_at"] = .string(Horodatage.iso(v + 1))
                }
                tables[table]![id] = .object(garder(o, tables[table]![id]))
            }
            guard q["select"] != nil else { return Reponse(statut: 201, corps: Data()) }
            return rep(.array((corps.tableau ?? []).compactMap { $0["id"].chaine }.map { ["id": .string($0), "updated_at": tables[table]![$0]?["updated_at"] ?? .null] }), 201)
        }
        if r.methode == "PATCH" {   // l'envoi sous condition (A2112) : la ligne, à cette date, sinon rien
            if refuseTout || refusee != nil { return rep([]) }   // RLS : zéro ligne, sans erreur
            guard let id = q["id"]?.dropFirst(3), let u = q["updated_at"]?.dropFirst(3), let l = tables[table]![String(id)],
                  Horodatage.ms(l["updated_at"].chaine ?? "") == Horodatage.ms(String(u)) else { return rep([]) }
            var o = (l.objet ?? [:]).merging(corps.objet ?? [:]) { _, n in n }
            if let n = Horodatage.ms(o["updated_at"]?.chaine ?? ""), n > maintenant { o["updated_at"] = .string(Horodatage.iso(maintenant)) }
            if let v = Horodatage.ms(l["updated_at"].chaine ?? ""), let n = Horodatage.ms(o["updated_at"]?.chaine ?? ""), n <= v { o["updated_at"] = .string(Horodatage.iso(v + 1)) }
            o = garder(o, l)
            tables[table]![String(id)] = .object(o)
            return rep([["id": .string(String(id)), "updated_at": o["updated_at"] ?? .null]])
        }
        if refuseProvenances, r.chemin.contains("data-%3E") { return rep(["message": "filtre"], 400) }
        var rows = Array(tables[table]!.values)
        if let v = q["scope_key"], v.hasPrefix("eq.") { rows = rows.filter { $0["scope_key"].chaine == String(v.dropFirst(3)) } }
        if let v = q["att_id"], v.hasPrefix("eq.") { rows = rows.filter { $0["att_id"].chaine == String(v.dropFirst(3)) } }
        if let v = q["library_id"], v == "is.null" { rows = rows.filter { $0["library_id"] == .null } }
        if let v = q["id"] {
            if v.hasPrefix("in.(") { let ids = Set(v.dropFirst(4).dropLast().split(separator: ",").map(String.init)); rows = rows.filter { ids.contains($0["id"].chaine ?? "") } }
            if v.hasPrefix("gt.") { let a = String(v.dropFirst(3)); rows = rows.filter { ($0["id"].chaine ?? "") > a } }
        }
        if let v = q["updated_at"], v.hasPrefix("gt.") {
            let t = Horodatage.ms(String(v.dropFirst(3))) ?? 0
            rows = rows.filter { (Horodatage.ms($0["updated_at"].chaine ?? "") ?? 0) > t }
        }
        if let v = q["updated_at"], v.hasPrefix("gte.") {
            let t = Horodatage.ms(String(v.dropFirst(4))) ?? 0
            rows = rows.filter { (Horodatage.ms($0["updated_at"].chaine ?? "") ?? 0) >= t }
        }
        if q["order"] == "id.asc" { rows.sort { ($0["id"].chaine ?? "") < ($1["id"].chaine ?? "") } }
        else { rows.sort { (Horodatage.ms($0["updated_at"].chaine ?? "") ?? 0) < (Horodatage.ms($1["updated_at"].chaine ?? "") ?? 0) } }
        for (k, v) in q where k.hasPrefix("data->") {
            let c = String(k.dropFirst(6))
            rows = rows.filter { r in v == "not.is.null" ? r["data"].objet?[c] != nil : (r["data"][c].tableau ?? []).contains { !($0["src"].tableau ?? []).isEmpty } }
        }
        if let l = q["limit"].flatMap(Int.init) { rows = Array(rows.prefix(l)) }
        let cs = (q["select"]?.split(separator: ",") ?? []).filter { $0.contains(":data->") }.map { String($0.split(separator: ":")[0]) }
        if !cs.isEmpty {
            rows = rows.map { r in
                var o: [String: JSON] = ["id": r["id"], "updated_at": r["updated_at"]]
                for c in cs { o[c] = r["data"][c] }
                return .object(o)
            }
        }
        return rep(.array(rows))
    }

    static func decouper(_ s: String) -> (String, [String: String]) {
        let p = s.split(separator: "?", maxSplits: 1).map(String.init)
        var q: [String: String] = [:]
        if p.count > 1 {
            for kv in p[1].split(separator: "&") {
                let x = kv.split(separator: "=", maxSplits: 1).map { String($0).removingPercentEncoding ?? String($0) }
                if x.count == 2 { q[x[0]] = x[1] }
            }
        }
        return (p[0], q)
    }
}

final class CoffreMemoire: CoffreSession, @unchecked Sendable {
    var d: Data?
    func lire() -> Data? { d }
    func ecrire(_ d: Data?) { self.d = d }
}

final class CoffreVerrouillable: CoffreSession, @unchecked Sendable {
    var d: Data?
    var verrou = false
    func lire() -> Data? { verrou ? nil : d }
    func ecrire(_ d: Data?) { self.d = d }
    func lecture() -> LectureCoffre { verrou ? .verrouille : (d.map(LectureCoffre.lu) ?? .vide) }
}

func dossierNeuf() -> URL { FileManager.default.temporaryDirectory.appendingPathComponent("sync-" + UUID().uuidString) }

// MARK: - Noyau pur

@Suite("Synchro · fonctions pures") struct SynchroPureTests {
    @Test func horodatages() {
        #expect(Horodatage.iso(0) == "1970-01-01T00:00:00.000Z")
        #expect(Horodatage.iso(1_798_464_300_123) == "2026-12-28T13:25:00.123Z")
        #expect(Horodatage.ms("2026-12-28T13:25:00.123456+00:00") == 1_798_464_300_123)
        #expect(Horodatage.ms("2026-12-28T14:25:00+01:00") == 1_798_464_300_000)
        #expect(Horodatage.ms("2026-12-28 13:25:00.1Z") == 1_798_464_300_100)
        #expect(Horodatage.ms("n'importe quoi") == nil)
    }

    @Test func lotsEtDecoupe() {
        #expect(Synchro.lot(1, taille: 0, cible: 100, max: 60) == 2)
        #expect(Synchro.lot(10, taille: 1000, cible: 100, max: 60) == 1)
        #expect(Synchro.lot(10, taille: 100, cible: 1000, max: 60) == 20)
        let l = Synchro.decoupe([40, 40, 40, 200, 10], cible: 100, max: 2) { $0 }
        #expect(l == [[40, 40], [40], [200], [10]])
    }

    @Test func empreinteDUneImageCommeLaPWA() {   // valeurs relevées sur `imgFp` de la PWA
        #expect(Synchro.empreinteImage("data:image/png;base64,iVBORw0KGgo=") == "c.emqazp")
        #expect(Synchro.empreinteImage("data:image/png;base64," + String(repeating: "QUJD", count: 500) + "==") == "1jm.ec3bso")
    }

    @Test func manquees() {
        let loc = ["a": Synchro.Locale(maj: 10, supprime: false, aEnvoyer: false),
                   "b": Synchro.Locale(maj: 10, supprime: true, aEnvoyer: false)]
        let L = [Synchro.Legere(id: "a", maj: 10, supprimee: false), Synchro.Legere(id: "b", maj: 5, supprimee: false),
                 Synchro.Legere(id: "c", maj: 1, supprimee: false), Synchro.Legere(id: "d", maj: 1, supprimee: true)]
        #expect(Synchro.manquees(L, locales: loc, corb: nil) == ["b", "c"])
        #expect(Synchro.manquees(L, locales: loc, corb: { _ in true }) == ["b", "c", "d"])
    }

    @Test func uneImageSansBinaireAttendSonFichier() {
        let row: JSON = ["id": "f1", "updated_at": "2026-12-28T13:25:00Z", "deleted_at": .null, "library_id": .null,
                         "data": ["title": "ACR", "images": [["id": "i1", "data": ""], ["id": "i2", "data": "data:image/png;base64,AA"]]]]
        let d = Synchro.donnees(row)!
        #expect(d["images"].tableau?.count == 1 && d["imgAttente"].tableau?.count == 1)
        #expect(d["updatedAt"].nombre == 1_798_464_300_000)
        #expect(Synchro.donnees(["id": "__proto__"]) == nil)
    }
}

// MARK: - La bibliothèque face au serveur

@Suite("Synchro · bibliothèque") @MainActor struct SynchroBibliothequeTests {
    func aide(_ b: Bibliotheque, _ titre: String) -> Aide {
        var a = Aide.vierge(); a.commun.titre = titre; b.enregistrer(a); return b.aide(a.id)!
    }

    func ligne(_ a: Aide, titre: String, maj: Double, supprime: Double? = nil) -> JSON {
        var x = a; x.commun.titre = titre; x.commun.modifieLe = maj; x.commun.supprimeLe = supprime
        return Synchro.ligne(.aide(x), proprietaire: "u1")
    }

    @Test func ceQuiEstAEnvoyer() {
        let dossier = dossierNeuf()
        let b = Bibliotheque(dossier: dossier)
        let a = aide(b, "ACR")
        #expect(b.aEnvoyer.contains { $0.id == a.id })
        b.marquerEnvoyes(b.aEnvoyer)
        #expect(!b.aEnvoyer.contains { $0.id == a.id })
        var m = b.aide(a.id)!; m.commun.titre = "ACR adulte"; m.commun.modifieLe += 5; b.enregistrer(m)
        #expect(b.aEnvoyer.contains { $0.id == a.id }, "modifiée depuis l'envoi")
        let relue = Bibliotheque(dossier: dossier)
        #expect(relue.envoi.envoye[a.id] != nil, "l'état d'envoi survit au lancement")
    }

    @Test func dernierEcrivainGagne() {
        let b = Bibliotheque(dossier: dossierNeuf())
        let a = aide(b, "ACR")
        b.marquerEnvoyes(b.aEnvoyer)
        let t = a.commun.modifieLe
        #expect(b.appliquerLignes([ligne(a, titre: "plus ancien", maj: t - 1000)], table: "cognitive_aids").isEmpty)
        #expect(b.aide(a.id)?.commun.titre == "ACR")
        #expect(b.appliquerLignes([ligne(a, titre: "d'ailleurs", maj: t + 1000)], table: "cognitive_aids").isEmpty)
        #expect(b.aide(a.id)?.commun.titre == "d'ailleurs")
        #expect(!b.aEnvoyer.contains { $0.id == a.id }, "reçue = déjà sur le serveur")
        // Une modification locale non envoyée, écrasée par plus récent : dite, et gardée dans les versions.
        var m = b.aide(a.id)!; m.commun.titre = "ici"; m.commun.modifieLe += 5; b.enregistrer(m)
        let ici = b.aide(a.id)!.commun.modifieLe
        #expect(b.appliquerLignes([ligne(a, titre: "là-bas", maj: ici + 1000)], table: "cognitive_aids") == ["ici"])
        #expect(b.versions(de: a.id).contains { $0.donnees["title"].chaine == "ici" })
    }

    @Test func suppressions() {
        let b = Bibliotheque(dossier: dossierNeuf())
        let a = aide(b, "ACR"), c = aide(b, "Anaphylaxie")
        b.marquerEnvoyes(b.aEnvoyer)
        // Supprimée ailleurs avec son contenu : dans la corbeille ici.
        let t = Date.now.timeIntervalSince1970 * 1000
        b.appliquerLignes([ligne(a, titre: "ACR", maj: t, supprime: t)], table: "cognitive_aids")
        #expect(b.aide(a.id)?.commun.supprimeLe != nil)
        // Effacée ici pour de bon : une tombe part, et une ligne plus ancienne ne la ressuscite pas.
        b.supprimer([c.id]); b.effacer([c.id])
        #expect(b.envoi.tombes[c.id] != nil)
        b.appliquerLignes([ligne(c, titre: "revenue", maj: c.commun.modifieLe)], table: "cognitive_aids")
        #expect(b.aide(c.id) == nil)
        b.tombesEnvoyees([c.id])
        #expect(b.envoi.tombes.isEmpty)
    }

    @Test func unTexteCoupeNeRepartPasEtUneTombeNEntreDansAucuneCorbeille() {
        let b = Bibliotheque(dossier: dossierNeuf())
        var p = Protocole.vierge(); p.commun.titre = "Long"; p.texte = String(repeating: "a", count: 60_000)
        var row = Synchro.ligne(.protocole(p), proprietaire: "u1").objet!
        row["updated_at"] = .string(Horodatage.iso(Date.now.timeIntervalSince1970 * 1000 + 1000))
        b.appliquerLignes([.object(row)], table: "protocols")
        #expect(b.protocole(p.id)?.texte.count == Migration.texteProtocoleMax)
        #expect(b.protocoleCoupe(p.id) && !b.aEnvoyer.contains { $0.id == p.id })
        var m = b.protocole(p.id)!; m.commun.modifieLe += 10; b.enregistrer(m)
        #expect(!b.aEnvoyer.contains { $0.id == p.id }, "jamais renvoyé coupé")
        let t = Synchro.ligneTombe(id: "x", EtatEnvoi.Tombe(table: "protocols", bibliotheque: nil, le: 5), proprietaire: "u1")
        #expect(t["deleted_at"].chaine == "1970-01-01T00:00:00.001Z")
    }

    @Test func premiereSynchroEtRoles() {
        let b = Bibliotheque(dossier: dossierNeuf())
        let mienne = aide(b, "ACR")
        b.premiereSynchro(serveurVide: false)
        #expect(b.aEnvoyer.map(\.id) == [mienne.id], "les exemples intacts restent ici, ce qui a été écrit part")
        b.poserCurseur("cognitive_aids", "2026-12-01T00:00:00.000Z")
        let lect = BibliothequePartagee(id: "L1", nom: "SAMU", role: .lecteur, sansIA: false)
        #expect(b.poserBibliotheques([lect]), "rejointe : tout reprendre")
        #expect(b.curseur("cognitive_aids") == "1970-01-01T00:00:00.000Z")
        #expect(!b.peutModifier("L1") && b.peutModifier(nil))
        b.poserCurseur("cognitive_aids", "2026-12-02T00:00:00.000Z")
        #expect(!b.poserBibliotheques([lect]))
        var ed = lect; ed.role = .editeur
        b.poserCurseurSuivi("2026-12-02T00:00:00.000Z")
        #expect(b.poserBibliotheques([ed]), "un rôle qui monte : tout reprendre (A796)")
        #expect(b.envoi.suiviCurseur.isEmpty, "le suivi aussi")
        #expect(b.peutModifier("L1") && b.nomBibliotheque("L1") == "SAMU")
    }
}

// MARK: - Le compte

@Suite("Compte · connexion") @MainActor struct CompteTests {
    @Test func connexionParCode() async throws {
        let s = FauxServeur(), c = CoffreMemoire()
        let k = Compte(transport: s, coffre: c)
        try await k.envoyerCode("v@exemple.fr")
        await #expect(throws: ErreurServeur.self) { try await k.verifierCode("v@exemple.fr", "000") }
        try await k.verifierCode("v@exemple.fr", "12345678")
        #expect(k.connecte && k.session?.utilisateur == "u1")
        #expect(Compte(transport: s, coffre: c).session?.email == "v@exemple.fr", "gardée dans le coffre")
        await k.deconnecter()
        #expect(!k.connecte && c.d == nil)
    }

    /// A2052 : un trousseau verrouillé (appareil pas encore déverrouillé) n'est pas une déconnexion — rien n'efface la
    /// session gardée, et elle revient au déverrouillage.
    @Test func coffreVerrouilleNEstPasDeconnecte() async throws {
        let s = FauxServeur(), c = CoffreVerrouillable()
        try await Compte(transport: s, coffre: c).verifierCode("v@exemple.fr", "12345678")
        let garde = c.d
        c.verrou = true
        let k = Compte(transport: s, coffre: c)
        #expect(!k.connecte && k.coffreVerrouille)
        await k.deconnecter()
        #expect(c.d == garde, "un coffre verrouillé n'est jamais effacé à l'aveugle")
        #expect(!k.relireCoffre())
        c.verrou = false
        #expect(k.relireCoffre() && k.session?.utilisateur == "u1" && !k.coffreVerrouille)
    }

    @Test func unSeulRafraichissementALaFois() async throws {
        let s = FauxServeur(), k = Compte(transport: s, coffre: CoffreMemoire())
        try await k.verifierCode("v@exemple.fr", "12345678")
        async let a = k.rafraichir()
        async let b = k.rafraichir()
        let (x, y) = await (a, b)
        #expect(x && y && s.rafraichissements == 1)
    }

    @Test func un401SeRattrapeUneFois() async throws {
        let s = FauxServeur(), k = Compte(transport: s, coffre: CoffreMemoire())
        try await k.verifierCode("v@exemple.fr", "12345678")
        s.jetonValide = "autre"                  // le jeton a été révoqué côté serveur
        s.sous { s.rafraichissements = 0 }
        let r = try await k.rpc("my_status")
        #expect(r == .string("approved") && s.rafraichissements == 1)
    }

    @Test func unePanneNeDeconnecteJamais() async throws {
        let s = FauxServeur(), k = Compte(transport: s, coffre: CoffreMemoire())
        try await k.verifierCode("v@exemple.fr", "12345678")
        s.horsLigne = true
        #expect(await k.rafraichir() == false && k.connecte)
        s.horsLigne = false; s.refusRafraichir = true
        #expect(await k.rafraichir() == false && !k.connecte, "un refus du serveur, lui, déconnecte")
    }

    /// Un filtre d'hôpital ou un portail Wi-Fi répond 403 par SA page, au milieu du chemin : ce n'est pas le serveur qui
    /// refuse. Se déconnecter là changeait d'espace, et les aides du compte quittaient l'écran.
    @Test func laPageDUnFiltreNeDeconnectePas() async throws {
        final class Filtre: Transport, @unchecked Sendable {
            let vrai: FauxServeur; var page: String?; var statut = 403
            init(_ v: FauxServeur) { vrai = v }
            func envoyer(_ r: Requete, a s: Serveur) async throws -> Reponse {
                if let page { return Reponse(statut: statut, corps: Data(page.utf8)) }
                return try await vrai.envoyer(r, a: s)
            }
        }
        let f = Filtre(FauxServeur()), k = Compte(transport: f, coffre: CoffreMemoire())
        try await k.verifierCode("v@exemple.fr", "12345678")
        for (statut, page) in [(403, "<html><body>Accès bloqué par votre établissement</body></html>"), (400, ""), (401, "[]"), (403, "{\"page\":\"portail\"}")] {
            f.statut = statut; f.page = page
            #expect(await k.rafraichir() == false && k.connecte, "déconnecté par « \(page) »")
        }
        // Le serveur lui-même, sous ses deux écritures.
        for corps in ["{\"error\":\"invalid_grant\"}", "{\"code\":400,\"error_code\":\"refresh_token_not_found\",\"msg\":\"Invalid Refresh Token\"}"] {
            f.page = nil; try await k.verifierCode("v@exemple.fr", "12345678")
            f.statut = 400; f.page = corps
            #expect(await k.rafraichir() == false && !k.connecte)
        }
    }

    @Test func messages() {
        #expect(Compte.message(ErreurServeur(statut: nil, message: ""), code: true).hasPrefix("Serveur injoignable"))
        #expect(Compte.message(ErreurServeur(statut: 403, message: ""), code: true) == "Code invalide ou expiré.")
        #expect(ProblemeSynchro.de(ErreurServeur(statut: 413, message: ""), etape: "envoi des aides").titre == "Contenu trop volumineux")
    }
}

// MARK: - La synchronisation de bout en bout

@Suite("Synchro · deux appareils") @MainActor struct SynchroDeuxAppareilsTests {
    func appareil(_ s: FauxServeur) async throws -> (Bibliotheque, Synchronisation) {
        let b = Bibliotheque(dossier: dossierNeuf())
        let k = Compte(transport: s, coffre: CoffreMemoire())
        try await k.verifierCode("v@exemple.fr", "12345678")
        return (b, Synchronisation(compte: k, bibliotheque: b))
    }

    /// A2003 : le marquage « vital » d'un minuteur survit à l'enregistrement, à la réouverture du même dossier, puis à un
    /// passage de synchro vers un autre appareil (le serveur porte `vital: true`).
    @Test func leMinuteurVitalEstGardeRelluEtSynchronise() async throws {
        let s = FauxServeur()
        let d = dossierNeuf()
        var a = Aide.vierge(); a.commun.titre = "Essai vital"
        a.minuteurs = Migration.aide(["timers": [["id": "v1", "type": "interval", "label": "Cycle", "seconds": 120, "vital": true]]]).minuteurs
        #expect(a.minuteurs.first?.vital == true)
        let b1 = Bibliotheque(dossier: d); b1.enregistrer(a)
        #expect(Bibliotheque(dossier: d).aide(a.id)?.minuteurs.first?.vital == true, "relu du même dossier")

        let k = Compte(transport: s, coffre: CoffreMemoire())
        try await k.verifierCode("v@exemple.fr", "12345678")
        let s1 = Synchronisation(compte: k, bibliotheque: b1)
        await s1.passer()
        #expect(s1.etat == .ok)
        #expect(s.tables["cognitive_aids"]?[a.id]?["data"]["timers"].tableau?.first?["vital"] == .bool(true))

        let (b2, s2) = try await appareil(s)
        await s2.passer()
        #expect(b2.aide(a.id)?.minuteurs.first?.vital == true, "reçu par un autre appareil")
        #expect(Bibliotheque(dossier: d).aide(a.id)?.minuteurs.first?.vital == true, "toujours vrai après le passage")
    }

    @Test func uneAideVaDUnAppareilALAutre() async throws {
        let s = FauxServeur()
        let (b1, s1) = try await appareil(s)
        var a = Aide.vierge(); a.commun.titre = "Hyperkaliémie"; b1.enregistrer(a)
        await s1.passer()
        #expect(s1.etat == .ok)
        #expect(s.tables["cognitive_aids"]?[a.id]?["data"]["title"].chaine == "Hyperkaliémie")
        #expect(!b1.aEnvoyer.contains { $0.id == a.id })

        let (b2, s2) = try await appareil(s)
        await s2.passer()
        #expect(s2.etat == .ok)
        #expect(b2.aide(a.id)?.commun.titre == "Hyperkaliémie")

        var m = b2.aide(a.id)!; m.commun.titre = "Hyperkaliémie sévère"; m.commun.modifieLe += 10_000; b2.enregistrer(m)
        await s2.passer()
        await s1.passer()
        #expect(b1.aide(a.id)?.commun.titre == "Hyperkaliémie sévère")

        b1.supprimer([a.id]); b1.effacer([a.id])
        await s1.passer()
        #expect(b1.envoi.tombes.isEmpty, "la tombe est partie")
        await s2.passer()
        #expect(b2.aide(a.id).map { $0.commun.supprimeLe != nil } ?? true, "supprimée sur l'autre appareil aussi")
    }

    /// `_reconcileTable` (A796) : l'accès à une bibliothèque retiré, ses éléments partent de l'appareil au passage suivant
    /// — sauf une modification pas encore envoyée ; le Perso ne bouge pas (essai de V, 29/12/2026).
    @Test func uneBibliothequeRetireePartDeLAppareil() async throws {
        let s = FauxServeur()
        let (b, sy) = try await appareil(s)
        var x = Aide.vierge(); x.commun.titre = "Partagée"; x.commun.bibliotheque = "L1"; x.commun.modifieLe = 1_000
        var y = Aide.vierge(); y.commun.titre = "Partagée, modifiée ici"; y.commun.bibliotheque = "L1"; y.commun.modifieLe = 1_000
        for a in [x, y] {
            var o = Synchro.ligne(.aide(a), proprietaire: "u2").objet!
            o["updated_at"] = .string(Horodatage.iso(s.horloge)); o["library_id"] = "L1"
            s.tables["cognitive_aids"]![a.id] = .object(o)
        }
        var p = Aide.vierge(); p.commun.titre = "Perso"; b.enregistrer(p)
        await sy.passer()
        #expect(sy.etat == .ok && b.aide(x.id) != nil && b.aide(y.id) != nil, "reçues")
        var m = b.aide(y.id)!; m.commun.titre = "Modifiée ici"; m.commun.modifieLe += 10; b.enregistrer(m)
        // L'accès est retiré : le serveur ne les renvoie plus.
        s.tables["cognitive_aids"]![x.id] = nil; s.tables["cognitive_aids"]![y.id] = nil
        await sy.passer()
        #expect(b.aide(x.id) == nil, "partie de l'appareil")
        // A2078 : une modification pas encore envoyée n'est pas perdue, elle va au Perso et se dit.
        #expect(b.aide(y.id) == nil && b.aides.contains { $0.commun.titre == "Modifiée ici" && $0.commun.bibliotheque == nil })
        #expect(sy.nonPubliees == ["Modifiée ici"])
        #expect(b.aide(p.id) != nil && s.tables["cognitive_aids"]![p.id] != nil, "le Perso ne bouge pas")
        #expect(b.envoi.tombes[x.id] == nil, "rien ne part vers le serveur")
    }

    /// Relecture de 15d597e : une liste qui passe pour complète mais ne l'est pas ne retire rien.
    func avecUneBibliotheque(_ s: FauxServeur) async throws -> (Bibliotheque, Synchronisation, Compte, String) {
        let b = Bibliotheque(dossier: dossierNeuf())
        let k = Compte(transport: s, coffre: CoffreMemoire())
        try await k.verifierCode("v@exemple.fr", "12345678")
        let sy = Synchronisation(compte: k, bibliotheque: b)
        var x = Aide.vierge(); x.commun.titre = "Partagée"; x.commun.bibliotheque = "L1"; x.commun.modifieLe = 1_000
        var o = Synchro.ligne(.aide(x), proprietaire: "u2").objet!
        o["updated_at"] = .string(Horodatage.iso(s.horloge)); o["library_id"] = "L1"
        s.tables["cognitive_aids"]![x.id] = .object(o)
        await sy.passer()
        #expect(b.aide(x.id) != nil, "reçue")
        return (b, sy, k, x.id)
    }

    @Test(arguments: ["<html><body>Portail Wi-Fi</body></html>", "{}"])
    func uneListeIllisibleNeRetireRien(_ corps: String) async throws {
        let s = FauxServeur()
        let (b, sy, _, id) = try await avecUneBibliotheque(s)
        s.sous { s.listeAides = Data(corps.utf8) }
        await sy.passer()
        #expect(b.aide(id) != nil, "une réponse qui n'est pas un tableau n'est pas une liste vide")
    }

    @Test func uneListeVideAlorsQuOnEstMembreNeRetireRien() async throws {
        let s = FauxServeur()
        let (b, sy, _, id) = try await avecUneBibliotheque(s)
        s.sous { s.membres = ["L1"] }
        s.sous { s.listeAides = Data("[]".utf8) }
        await sy.passer()
        #expect(b.aide(id) != nil, "membre d'une bibliothèque, le vide total n'est pas crédible")
    }

    @Test func uneListeLuePendantUnChangementDeCompteNeRetireRien() async throws {
        let s = FauxServeur()
        let (b, sy, k, id) = try await avecUneBibliotheque(s)
        s.tables["cognitive_aids"]![id] = nil
        s.sous {
            s.apresListe = { s.sous { s.uid = "u9"; s.apresListe = nil }; try? await k.verifierCode("w@exemple.fr", "12345678") }
        }
        await sy.passer()
        #expect(k.session?.utilisateur == "u9", "un autre compte s'est connecté pendant la lecture")
        #expect(b.aide(id) != nil, "la liste lue n'était plus celle du compte connecté")
    }

    /// Relecture de 557b7eb : le compte qui fait foi est celui du DÉBUT du passage, pas celui du début de la liste.
    @Test(arguments: ["/rest/v1/memberships", "updated_at=gt."])
    func unChangementDeCompteEnCoursDePassageNeRetireRien(_ motif: String) async throws {
        let s = FauxServeur()
        s.sous { s.membres = ["L1"] }
        let (b, sy, k, id) = try await avecUneBibliotheque(s)
        #expect(b.envoi.partagees.contains { $0.id == "L1" })
        s.tables["cognitive_aids"]![id] = nil
        s.sous {
            s.apresMotif = motif
            // le nouveau compte n'est membre de rien
            s.apresListe = { s.sous { s.uid = "u9"; s.membres = []; s.apresListe = nil }; try? await k.verifierCode("w@exemple.fr", "12345678") }
        }
        await sy.passer()
        #expect(k.session?.utilisateur == "u9", "un autre compte s'est connecté pendant le passage")
        #expect(b.aide(id) != nil, "rien ne part de l'ancien espace")
        #expect(b.envoi.partagees.contains { $0.id == "L1" }, "ses bibliothèques (et donc leurs catégories) restent")
    }

    @Test func lElementALEcranAttendLaSynchroSuivante() async throws {
        let s = FauxServeur()
        let (b, sy, _, id) = try await avecUneBibliotheque(s)
        s.tables["cognitive_aids"]![id] = nil
        b.aLEcran.insert(id)
        await sy.passer()
        #expect(b.aide(id) != nil, "ouverte : elle reste")
        b.aLEcran.remove(id)
        await sy.passer()
        #expect(b.aide(id) == nil, "refermée : elle part")
    }

    @Test func lesCategoriesEtLAccesDirectSuivent() async throws {
        let s = FauxServeur()
        let (b1, s1) = try await appareil(s)
        await s1.passer()
        let c = b1.creerCategorie("Pédiatrie")!
        let k = b1.creerCollection("Garde de nuit")!
        await s1.passer()
        let doc = s.tables["category_sets"]?["personal:u1"]?["data"]
        #expect(doc?["categories"].tableau?.contains { $0["name"].chaine == "Pédiatrie" } == true)
        // Une préférence de la PWA, que l'app ne lit pas, reste dans le document.
        var ligne = s.tables["category_sets"]!["personal:u1"]!.objet!
        ligne["data"] = .object((doc?.objet ?? [:]).merging(["prefs": ["theme": "dark"]]) { a, _ in a })
        ligne["updated_at"] = .string(Horodatage.iso(Date.now.timeIntervalSince1970 * 1000 + 5000))
        s.tables["category_sets"]!["personal:u1"] = .object(ligne)
        let (b2, s2) = try await appareil(s)
        await s2.passer()
        #expect(b2.categorie(c.id)?.nom == "Pédiatrie" && b2.collections.contains { $0.id == k.id })
        b2.supprimerCollection(k.id)
        await s2.passer()
        #expect(s.tables["category_sets"]?["personal:u1"]?["data"]["prefs"]["theme"].chaine == "dark")
        await s1.passer()
        #expect(!b1.collections.contains { $0.id == k.id })
    }

    @Test func uneTacheVaEtVientEtSeSupprime() async throws {
        let s = FauxServeur()
        let (b1, s1) = try await appareil(s)
        var a = Aide.vierge(); a.commun.titre = "ACR"; b1.enregistrer(a)
        let t = ElementSuivi(ent: a.id, type: .revoir, corps: "les doses")
        b1.ajouterTache(t)
        await s1.passer()
        #expect(s.tables["aid_followups"]?[t.id]?["body"].chaine == "les doses")
        let (b2, s2) = try await appareil(s)
        await s2.passer()
        #expect(b2.suivi.first { $0.id == t.id }?.type == .revoir)
        b2.basculerFait(t.id)
        await s2.passer()
        await s1.passer()
        #expect(b1.suivi.first { $0.id == t.id }?.fait ?? 0 > 0, "faite ailleurs")
        b1.supprimerSuivi(t.id)
        await s1.passer()
        #expect(s.tables["aid_followups"]?[t.id]?["deleted"] == .bool(true) && b1.envoi.suiviTombes.isEmpty)
        await s2.passer()
        #expect(!b2.suivi.contains { $0.id == t.id }, "supprimée ailleurs")
    }

    @Test func uneLectureSeReprendSurLAutreAppareil() async throws {
        let s = FauxServeur()
        let (b1, s1) = try await appareil(s)
        var p = Protocole.vierge(); p.commun.titre = "Hyperkaliémie"; p.texte = "# Conduite\n- ECG"; b1.enregistrer(p)
        await s1.passer()
        b1.reprendrePoser(LectureAReprendre(protocole: p.id, ligne: 1, hauteur: 0, section: "Conduite", rang: 0, pourcent: 40,
                                            empreinte: EtatReprendre.empreinte(p.texte)))
        await s1.passer()
        #expect(s.tables["user_state"]?["u1:repr"] != nil && b1.envoi.etatSale.isEmpty)
        let (b2, s2) = try await appareil(s)
        await s2.passer()
        #expect(b2.lectureAReprendre(.protocole, p.id)?.h == "Conduite", "laissée au téléphone, reprise à l'ordinateur")
        b2.reprendreRetirer(.protocole, p.id)
        await s2.passer()
        await s1.passer()
        #expect(b1.lectureAReprendre(.protocole, p.id) == nil, "finie ici, retirée partout")
    }

    @Test func laVeilleSuitLeCompte() async throws {
        let s = FauxServeur()
        let (b1, s1) = try await appareil(s)
        await s1.passer()
        var p = Protocole.vierge(); p.commun.titre = "Hyperkaliémie"; b1.enregistrer(p)
        b1.reglerVeille { $0.active = true; $0.toutes = true; $0.reglages[p.id] = .aLaMain(["hyperkalemia"])
            $0.parutions["pm:123"] = Parution(titre: "Étude", revue: "BMJ", date: "2026-10", rang: .essai)
            var t = EtatVeille.Trouve(); t.ids = ["pm:123"]; $0.trouves[p.id] = t }
        let x = try #require(b1.calculVeille.toutes.first { $0.id == "pm:123" })
        b1.ecarter(x)
        await s1.passer()
        #expect(s.tables["user_state"]?["u1:veille"]?["data"]["on"] == .bool(true) && b1.envoi.etatSale.isEmpty)
        let (b2, s2) = try await appareil(s)
        await s2.passer()
        #expect(b2.veille.active && b2.veille.toutes, "activée et réglée sur un appareil, sur les deux")
        #expect(b2.veille.marques["pm:123"]?.s == .ecartee, "écartée ici, écartée là")
        b2.reglerVeille { $0.toutes = false }
        b2.remettre(x)
        await s2.passer(); await s1.passer()
        #expect(b1.veille.active && !b1.veille.toutes, "le réglage le plus récent gagne")
        #expect(b1.veille.marques["pm:123"]?.s != .ecartee)
        let n = s.appels.count
        await s1.passer(); await s2.passer(); await s1.passer()
        #expect(!s.appels[n...].contains { $0.hasPrefix("POST /rest/v1/user_state") }, "rien ne fait la navette")
    }

    /// A2206 : deux appareils ouverts ensemble ; ce que l'un vient de faire lire, l'autre ne le redemande pas.
    @Test func uneLectureDOfficeNeSePaiePasDeuxFois() async throws {
        let s = FauxServeur(), ia = ServeurIA()
        ia.moi = ["ok": true, "keys": [["p": "claude", "m": "m-1", "h": "WXYZ", "a": true]], "used": 0, "max": 60, "auto": 0]
        let ok: JSON = ["ok": true, "n": 1, "a": 1, "abs": "Calcium gluconate remains the first-line treatment.",
                        "text": #"{"acces":"resume","niveau":"reco","points":[{"cite":"Gluconate de calcium en première intention.","effet":"confirme","src":"Calcium gluconate remains the first-line treatment.","note":""}],"absents":[]}"#]
        ia.reponses = [(200, ok), (200, ok)]
        func service(_ b: Bibliotheque, _ y: Synchronisation) async throws -> ServiceIA {
            let c = Compte(transport: ia, coffre: CoffreMemoire())
            try await c.verifierCode("v@exemple.fr", "12345678")
            let x = ServiceIA(c, b, attendre: { _ in })
            x.relever = { await y.releverEtat() }
            return x
        }
        let (b1, s1) = try await appareil(s)
        await s1.passer()
        var p = Protocole.vierge(); p.commun.titre = "Hyperkaliémie"; p.commun.statut = .validee; p.texte = "# Traiter\n\nGluconate de calcium en première intention."
        b1.enregistrer(p)
        // Chaque appareil fait sa recherche (gratuite) et trouve la même parution.
        func chercher(_ b: Bibliotheque) {
            b.reglerVeille { $0.active = true; $0.reglages[p.id] = .aLaMain(["hyperkalemia"])
                $0.parutions["pm:1"] = Parution(titre: "Étude", revue: "BMJ", date: "2999-10", rang: .reco)
                var t = EtatVeille.Trouve(); t.ids = ["pm:1"]; $0.trouves[p.id] = t }
        }
        chercher(b1)
        b1.reglerIA { $0.poser(.normal) }
        await s1.passer()
        let (b2, s2) = try await appareil(s)
        await s2.passer()
        chercher(b2)
        let x1 = try await service(b1, s1), x2 = try await service(b2, s2)
        await x1.relire(); await x2.relire()
        #expect(x1.aLireDOffice.count == 1 && x2.aLireDOffice.count == 1, "les deux la proposent")
        await x1.lireDOffice()
        await x2.lireDOffice()
        #expect(ia.envois.count == 1, "une seule demande payée")
        #expect(b2.veille.marques["pm:1"]?.lueParIA == .confirme && x2.aLireDOffice.isEmpty)
        // L'état du compte illisible : rien n'est demandé.
        b1.reglerVeille { $0.parutions["pm:2"] = Parution(titre: "Autre", revue: "BMJ", date: "2999-11", rang: .reco); $0.trouves[p.id]?.ids.append("pm:2") }
        x1.relever = { false }
        #expect(x1.aLireDOffice.count == 1)
        await x1.lireDOffice()
        #expect(ia.envois.count == 1)
    }

    /// A2207 : une lecture et la révision suivent le compte ; rien ne fait la navette ; un serveur d'avant ne bloque pas le reste.
    @Test func lesLecturesEtLaRevisionSuiventLeCompte() async throws {
        let s = FauxServeur()
        s.clesInconnues = ["lec", "appr"]
        let (b1, s1) = try await appareil(s)
        await s1.passer()
        var p = Protocole.vierge(); p.commun.titre = "Hyperkaliémie"; p.texte = "# Traiter\n\nGluconate de calcium en première intention."
        b1.enregistrer(p)
        let e = b1.element(p.id)!, l = CalculVeille.Ligne(id: "pm:1", p: Parution(titre: "Étude", revue: "BMJ", date: "2027-01", rang: .reco), els: [], flux: nil)
        let L = IA.lire(["acces": "resume", "niveau": "reco", "points": [["cite": "Gluconate de calcium en première intention.", "effet": "confirme", "src": "Calcium first."]], "absents": []],
                        texte: p.texte, source: "Calcium first.", article: false)
        b1.lectureRecue(l, e, try #require(LectureDemandee(l, e)), L, demandee: true)
        #expect(b1.ia.officeFaites == 0 && b1.veille.lectures["pm:1"]?.demandee == true, "une lecture demandée ne compte pas dans le plafond d'office")
        let c = IA.Cas(situation: "Un homme de 60 ans.", question: "Que faites-vous ?", cite: ["Gluconate de calcium en première intention."])
        _ = b1.casRecu(c, sur: e, lieu: .smur, portee: .retenue, chapitre: nil, hebdo: true)
        b1.reglerVeille { $0.active = true }
        await s1.passer()
        #expect(s1.etat == .ok && s.tables["user_state"]?["u1:veille"] != nil && s.tables["user_state"]?["u1:lec"] == nil, "serveur d'avant : la veille passe quand même")
        // Le serveur est mis à jour ; l'app rouverte envoie ce qui attendait.
        s.clesInconnues = []
        let k = Compte(transport: s, coffre: CoffreMemoire()); try await k.verifierCode("v@exemple.fr", "12345678")
        let s1b = Synchronisation(compte: k, bibliotheque: b1)
        await s1b.passer()
        #expect(s.tables["user_state"]?["u1:lec"] != nil && s.tables["user_state"]?["u1:appr"] != nil && b1.envoi.etatSale.isEmpty)
        let (b2, s2) = try await appareil(s)
        await s2.passer()
        #expect(b2.veille.lectures["pm:1"] == b1.veille.lectures["pm:1"] && b2.veille.marques["pm:1"]?.lueParIA == .confirme)
        #expect(b2.casGarde(.smur, p.id)?.situation == "Un homme de 60 ans." && b2.apprendre.casJoues == [p.id])
        let n = s.appels.count
        await s1b.passer(); await s2.passer(); await s1b.passer()
        #expect(!s.appels[n...].contains { $0.hasPrefix("POST /rest/v1/user_state") }, "rien ne fait la navette")
    }

    /// A2207 : un texte commencé ici se voit là ; intégré là, il disparaît ici, une fois l'aide arrivée au compte.
    @Test func lesTextesATraiterSuiventLeCompte() async throws {
        let s = FauxServeur()
        let (b1, s1) = try await appareil(s), (b2, s2) = try await appareil(s)
        await s1.passer(); await s2.passer()
        var x = EcritureIA(etat: .ecrit, genre: .protocole, le: 1000, titre: "Choc\u{0}")
        b1.poserEcriture(x); b1.ecritureIci(x.id, true)
        await s1.releverTextes(); await s2.releverTextes()
        #expect(b2.ecriture(x.id)?.etat == .ecrit && !b2.sEcritIci(x.id) && b2.ecriture(x.id)?.titre == "Choc", "en cours ailleurs, jamais « interrompu »")
        let m = try #require(b2.ecriture(x.id)).m
        #expect(b2.ecriture(x.id)?.arretee(m + 60_000) == false && b2.ecriture(x.id)?.arretee(m + 16 * 60_000) == true)
        // Rouvert, l'autre appareil ne la dit pas interrompue ; celui qui écrivait, si.
        #expect(Bibliotheque(dossier: b2.dossier).ecriture(x.id)?.etat == .ecrit && Bibliotheque(dossier: b1.dossier).ecriture(x.id)?.code == "interrompu")
        x = b1.ecriture(x.id)!; x.etat = .prete; x.titre = "Choc"; x.texte = "# Choc\n\nRemplissage."
        b1.poserEcriture(x); b1.ecritureIci(x.id, false)
        await s1.releverTextes(); await s2.releverTextes()
        #expect(b2.ecriture(x.id)?.etat == .prete)
        let n = s.appels.count
        await s1.releverTextes(); await s2.releverTextes()
        #expect(!s.appels[n...].contains { $0.hasPrefix("POST /rest/v1/ia_textes") || $0.contains("id,data") }, "rien ne se renvoie ni ne se relit")
        // Intégré sur le second : la fin attend que le protocole soit arrivé.
        let p = try #require(b2.integrerEcriture(x.id))
        await s2.releverTextes()
        #expect(s.tables["ia_textes"]?[x.id]?["data"]["fin"] != 1, "le protocole n'est pas encore au compte")
        await s2.passer()
        #expect(s.tables["protocols"]?[p] != nil && s.tables["ia_textes"]?[x.id]?["data"]["fin"] == 1 && s.tables["ia_textes"]?[x.id]?["data"]["x"].estNul == true)
        var arrete: String?
        b1.surEcritureRetiree = { arrete = $0 }
        await s1.passer()
        #expect(b1.ecriture(x.id) == nil && arrete == x.id && b1.protocole(p) != nil)
        b2.poserEcriture(x)   // une copie restée quelque part
        await s2.releverTextes()
        #expect(b2.ecriture(x.id) == nil, "un texte fini ne revient pas")
        // Un serveur sans la table : tout le reste passe.
        s.tables["ia_textes"] = nil
        let (b3, s3) = try await appareil(s)
        b3.poserEcriture(EcritureIA(etat: .prete, genre: .aide, le: 1, titre: "Ici"))
        await s3.passer()
        #expect(s3.etat == .ok && b3.ecritures.count == 1)
    }

    /// A2203 : les réglages de l'IA suivent le compte, jamais ce qui est branché.
    @Test func lesReglagesDeLIASuiventLeCompte() async throws {
        let s = FauxServeur()
        let (b1, s1) = try await appareil(s)
        await s1.passer()
        #expect(s.tables["user_state"]?["u1:ia"] == nil, "jamais réglée : rien ne part")
        b1.reglerIA { $0.poser(.normal); $0.cle = CleIA(f: .claude, modele: "m", fin: "WXYZ"); $0.consignes[.cas] = "Courte." }
        await s1.passer()
        let d = try #require(s.tables["user_state"]?["u1:ia"]?["data"])
        #expect(d["on"] == true && d["srv"].estNul && !String(decoding: d.ecrire(), as: UTF8.self).contains("WXYZ"))
        let (b2, s2) = try await appareil(s)
        await s2.passer()
        #expect(b2.ia.active && b2.ia.niveau == .normal && b2.ia.consignes[.cas] == "Courte." && b2.ia.cle == nil)
        b2.reglerIA { $0.revision = false }
        await s2.passer(); await s1.passer()
        #expect(!b1.ia.revision && b1.ia.cle != nil, "ce qui est branché reste")
        let n = s.appels.count
        await s1.passer(); await s2.passer(); await s1.passer()
        #expect(!s.appels[n...].contains { $0.hasPrefix("POST /rest/v1/user_state") }, "rien ne fait la navette")
    }

    /// A892 : un geste sur la parution d'un protocole de l'équipe vaut pour l'équipe ; le serveur ne reçoit ni nom ni compte.
    @Test func luVautPourLaBibliotheque() async throws {
        let s = FauxServeur(); s.membres = ["libA"]
        let (b1, s1) = try await appareil(s)
        await s1.passer()
        var p = Protocole.vierge(); p.commun.titre = "Hyperkaliémie"; p.commun.bibliotheque = "libA"; b1.enregistrer(p)
        b1.reglerVeille { $0.active = true; $0.reglages[p.id] = .aLaMain(["hyperkalemia"])
            $0.parutions["pm:77"] = Parution(titre: "Étude", revue: "BMJ", date: "2026-10", rang: .essai)
            var t = EtatVeille.Trouve(); t.ids = ["pm:77"]; $0.trouves[p.id] = t }
        b1.marquerLue([try #require(b1.calculVeille.toutes.first { $0.id == "pm:77" })])
        await s1.passer()
        let l = try #require(s.tables["veille_lu"]?["libA|pm:77"])
        #expect(l["s"].chaine == "lu" && Set((l.objet ?? [:]).keys) == ["library_id", "pub", "s", "updated_at"])
        #expect(b1.equipeVeille.aEnvoyer.isEmpty)
        let (b2, s2) = try await appareil(s)
        await s2.passer()
        #expect(b2.equipeVeille.st["libA"]?["pm:77"]?.s == .lue)
        let n = s.appels.count
        await s2.passer()
        #expect(!s.appels[n...].contains { $0.hasPrefix("POST /rest/v1/veille_lu") })
        // Un lecteur n'envoie rien, ne lit rien.
        let s3 = FauxServeur(); s3.membres = ["libA"]; s3.role = "viewer"
        let (_, k3) = try await appareil(s3)
        await k3.passer()
        #expect(!s3.appels.contains { $0.contains("veille_lu") })
    }

    @Test func unDocumentPDFVaDUnAppareilALAutre() async throws {
        let s = FauxServeur()
        let (b1, s1) = try await appareil(s)
        let pdf = Data("%PDF-1.4 essai".utf8)
        var a = Aide.vierge(); a.commun.titre = "ACR"
        guard case .success(let doc) = b1.joindreDocument(pdf, nom: "reco.pdf", deja: 0) else { Issue.record("PDF refusé"); return }
        a.commun.documents = [doc]; b1.enregistrer(a)
        await s1.passer()
        #expect(s.stockage["u/u1/\(doc.id).pdf"] == pdf)
        let (b2, s2) = try await appareil(s)
        await s2.passer()
        #expect(b2.document(doc.id) == pdf, "le PDF arrive sur l'autre appareil")
        let avant = s.appels.count
        await s2.passer()
        #expect(!s.appels[avant...].contains { $0.contains("/storage/") && !$0.contains("/object/list/") }, "rien ne repart ni ne se retélécharge")
        // Vérifié une fois par lancement (A767) : le fichier effacé du serveur repart d'un appareil qui l'a.
        s.stockage["u/u1/\(doc.id).pdf"] = nil
        let k = Synchronisation(compte: s1.compte, bibliotheque: b1)
        await k.passer()
        #expect(s.stockage["u/u1/\(doc.id).pdf"] == pdf, "noté envoyé, absent du serveur : renvoyé")
        let n = s.listes
        await k.passer()
        #expect(s.listes == n, "une seule liste par lancement")
    }

    @Test func uneImageEnReferenceArriveDuStockage() async throws {
        let s = FauxServeur()
        let (b, sy) = try await appareil(s)
        let png = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 0])
        var a = Aide.vierge(); a.commun.titre = "Écrite dans la PWA"
        var l = Synchro.ligne(.aide(a), proprietaire: "u1").objet!
        var d = l["data"]!.objet!
        d["images"] = [["id": "im1", "w": 4, "h": 3, "mime": "image/png", "size": 12, "fp": "x"]]
        l["data"] = .object(d); s.tables["cognitive_aids"]![a.id] = .object(l)
        s.stockage["u/u1/im1.png"] = png
        await sy.passer()
        #expect(b.aide(a.id)?.commun.images.first?.donnees == "data:image/png;base64," + png.base64EncodedString())
        #expect(b.aide(a.id)?.commun.imagesEnAttente.isEmpty == true)
        #expect(!b.aEnvoyer.contains { $0.id == a.id }, "rien à renvoyer")
        #expect(Bibliotheque.typeImage(Data("pas une image".utf8)) == nil)
    }

    /// A653, A761 : le premier chargement se dit, et se compte, jusqu'aux aides et aux protocoles ; il ne revient pas.
    @Test func lePremierChargementSeDitEtSeCompte() async throws {
        let s = FauxServeur()
        let (b, sy) = try await appareil(s)
        #expect(sy.premierChargement)
        await sy.passer()
        #expect(!sy.premierChargement, "un compte vide n'est plus « en chargement » après son passage")
        let png = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 0])
        for k in 0..<8 {
            var p = Protocole.vierge(); p.commun.titre = "P\(k)"
            var l = Synchro.ligne(.protocole(p), proprietaire: "u1").objet!, d = l["data"]!.objet!
            d["images"] = [["id": .string("im\(k)"), "w": 4, "h": 3, "mime": "image/png", "size": 12, "fp": "x"]]
            l["data"] = .object(d); s.tables["protocols", default: [:]][p.id] = .object(l); s.stockage["u/u1/im\(k).png"] = png
        }
        let neuf = Synchronisation(compte: sy.compte, bibliotheque: Bibliotheque(dossier: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)))
        #expect(neuf.premierChargement)
        var vus: [Synchronisation.Progres] = [], pendant = Set<Bool>()
        let t = Task { @MainActor in while !Task.isCancelled { if let p = neuf.progres, vus.last != p { vus.append(p); if p.quoi == "images" { pendant.insert(neuf.premierChargement) } }; await Task.yield() } }
        await neuf.passer(); t.cancel()
        #expect(neuf.etat == .ok && !neuf.premierChargement && neuf.progres == nil)
        #expect(vus.contains { $0.quoi == "protocoles" && $0.total == 8 }, "\(vus.map(\.mot))")
        #expect(vus.last { $0.quoi == "images" }.map { $0.fait == 8 || $0.fait == 7 } == true && pendant == [false], "l'accueil se montre avant les images (A887)")
        #expect(vus.allSatisfy { $0.fait <= $0.total })
        _ = b
    }

    /// A2098 : pendant que les images arrivent, leur place le dit ; introuvable, ou synchro finie, elle ne le promet plus.
    @Test func uneImageEnRouteLeDit() async throws {
        let s = FauxServeur()
        let (_, sy) = try await appareil(s)
        var p = Protocole.vierge(); p.commun.titre = "P"
        var l = Synchro.ligne(.protocole(p), proprietaire: "u1").objet!, d = l["data"]!.objet!
        d["images"] = .array(["la", "nulle"].map { ["id": .string($0), "w": 4, "h": 3, "mime": "image/png", "size": 12, "fp": "x"] })
        l["data"] = .object(d); s.tables["protocols", default: [:]][p.id] = .object(l)
        s.stockage["u/u1/la.png"] = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 0])
        #expect(!sy.enReception("la"))
        func pendant() async -> [Set<Bool>] {
            var v = [Set<Bool>(), []]
            let t = Task { @MainActor in while !Task.isCancelled { if case .enCours = sy.etat { v[0].insert(sy.enReception("la")); v[1].insert(sy.enReception("nulle")) }; await Task.yield() } }
            await sy.passer(); t.cancel(); return v
        }
        #expect(await pendant()[0] == [true])
        #expect(!sy.enReception("la") && !sy.enReception("nulle"))
        #expect(await pendant()[1] == [false], "cherchée en vain : plus promise")
    }

    /// A781 (`rxPrio`) : au premier jour d'un gros compte, l'élément qu'on ouvre reçoit ses images avant les autres.
    @Test func lesImagesDeLElementOuvertPassentDevant() async throws {
        let s = FauxServeur()
        let (b, sy) = try await appareil(s)
        let png = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 0])
        var ids: [String] = []
        for k in 0..<4 {
            var p = Protocole.vierge(); p.commun.titre = "P\(k)"; ids.append(p.id)
            var l = Synchro.ligne(.protocole(p), proprietaire: "u1").objet!, d = l["data"]!.objet!
            d["images"] = .array((0..<2).map { ["id": .string("im\(k)\($0)"), "w": 4, "h": 3, "mime": "image/png", "size": 12, "fp": "x"] })
            l["data"] = .object(d); s.tables["protocols", default: [:]][p.id] = .object(l)
            for j in 0..<2 { s.stockage["u/u1/im\(k)\(j).png"] = png }
        }
        b.aLEcran = [ids[2]]
        await sy.passer()
        let recues = s.appels.filter { $0.contains("/object/attachments/") }.compactMap { a in a.range(of: "im[0-9]+", options: .regularExpression).map { String(a[$0]) } }
        #expect(recues.count == 8 && Set(recues.prefix(2)) == ["im20", "im21"], "ordre : \(recues)")
    }

    /// A1560 : copié dans Perso avant d'avoir reçu ses images, un élément les cherche aussi là où elles sont.
    @Test func uneCopieFaiteAvantLesImagesLesRecoit() async throws {
        let s = FauxServeur()
        s.sous { s.membres = ["L1"]; s.role = "viewer" }
        let (b, sy) = try await appareil(s)
        let png = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 0])
        var a = Aide.vierge(); a.commun.titre = "De l'équipe"; a.commun.bibliotheque = "L1";
        var l = Synchro.ligne(.aide(a), proprietaire: "u2").objet!
        var d = l["data"]!.objet!
        d["images"] = [["id": "im1", "w": 4, "h": 3, "mime": "image/png", "size": 12, "fp": "x"]]
        l["data"] = .object(d); s.tables["cognitive_aids"]![a.id] = .object(l)
        await sy.passer()   // les fichiers ne répondent pas encore
        let copie = try #require(b.dupliquer(a.id))
        #expect(copie.commun.bibliotheque == nil && copie.commun.imagesEnAttente.count == 1)
        b.supprimer([a.id])
        s.stockage["l/L1/im1.png"] = png
        let neuf = Synchronisation(compte: sy.compte, bibliotheque: b)
        await neuf.passer()
        #expect(b.aide(copie.id)?.commun.images.count == 1, "l'image est au chemin de la bibliothèque d'origine")
        #expect(s.stockage["u/u1/im1.png"] == png, "elle remonte au chemin de la copie, pour les autres appareils")
    }

    @Test func uneImageVoyageEnFichierEtRevientEntiere() async throws {
        let s = FauxServeur()
        let (b1, s1) = try await appareil(s)
        let png = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 1, 2, 3, 4])
        let url = "data:image/png;base64," + png.base64EncodedString()
        var a = Aide.vierge(); a.commun.titre = "Illustrée"
        let bloc = a.blocs[0].id
        let id = a.ajouterImage(url, l: 4, h: 3, bloc: bloc)!
        b1.enregistrer(a)
        await s1.passer()
        #expect(s.stockage["u/u1/\(id).png"] == png, "le fichier est monté")
        let d = s.tables["cognitive_aids"]![a.id]!["data"]
        #expect(d["images"].tableau![0]["data"] == nil, "la ligne est allégée")
        #expect(d["images"].tableau![0]["fp"].chaine == Synchro.empreinteImage(url))
        #expect(d["blocks"].tableau![0]["imageRef"].chaine == id)

        let (b2, s2) = try await appareil(s)
        await s2.passer()
        let r = b2.aide(a.id)!
        #expect(r.commun.images.first?.donnees == url)
        #expect(r.blocs[0].image == url, "le bloc l'affiche de nouveau")
        #expect(r.commun.imagesEnAttente.isEmpty)
    }

    @Test func uneImageNonConfirmeeResteDansLaLigne() {
        var a = Aide.vierge()
        _ = a.ajouterImage("data:image/png;base64,iVBORw0KGgo=", l: 1, h: 1, bloc: a.blocs[0].id)
        let l = Synchro.ligne(.aide(a), proprietaire: "u1", carte: [:])
        #expect(l["data"]["images"].tableau![0]["data"].chaine != nil)
        #expect(l["data"]["blocks"].tableau![0]["image"].chaine != nil)
    }

    @Test func rejoindreOuRefuserUneInvitation() async throws {
        let s = FauxServeur()
        s.invitationsEnAttente = ["lib1", "lib2"]
        let (_, sy) = try await appareil(s)
        await sy.passer()
        #expect(sy.invitations.map(\.id) == ["lib1", "lib2"])
        #expect(await sy.repondre(sy.invitations[0], accepter: true) == .rejointe)
        #expect(s.rejointes == ["lib1"])
        let i2 = sy.invitations[0]
        #expect(await sy.repondre(i2, accepter: false) == .refusee)
        #expect(sy.invitations.isEmpty)
        #expect(await sy.repondre(i2, accepter: true) == .introuvable, "retirée entre-temps : jamais un succès")
    }

    @Test func uneNotePersonnelleSuitLeCompte() async throws {
        let s = FauxServeur()
        let (b1, s1) = try await appareil(s)
        let id = b1.aides[0].id
        b1.ecrireNote(id, "Mon repère local")
        await s1.passer()
        #expect(s.tables["aid_notes"]?[id]?["note"].chaine == "Mon repère local")
        #expect(b1.notesAEnvoyer.isEmpty)

        let (b2, s2) = try await appareil(s)
        await s2.passer()
        #expect(b2.notePerso(id) == "Mon repère local")
        b2.ecrireNote(id, "  ")
        await s2.passer()
        await s1.passer()
        #expect(b1.notePerso(id) == "", "l'effacement voyage")
        // une note en cours ici ne se perd pas
        b1.ecrireNote(id, "Tapée ici")
        b1.notesRecues([(id, "Distante", 9_999_999_999_999)])
        #expect(b1.notePerso(id) == "Distante\n\nTapée ici", "écrite plus tard ailleurs : les deux se gardent")
    }

    @Test func lHistoriqueSuitLeCompteSeulementSiOnLeChoisit() async throws {
        let s = FauxServeur()
        let (b1, s1) = try await appareil(s)
        let a = b1.aides[0]
        let t0 = Date(timeIntervalSince1970: 1_798_426_800)
        _ = b1.demarrer(a, t: t0)
        b1.modifier(a) { $0.basculer(0, aide: a, t: t0.addingTimeInterval(5)); $0.horodater("Intubé", t: t0.addingTimeInterval(9)) }
        b1.terminer(a, t: t0.addingTimeInterval(600))
        let id = try #require(b1.historique.first?.id)
        await s1.passer()
        #expect(s.tables["sessions"]!.isEmpty, "fermé par défaut : rien ne monte")

        b1.suivreHistorique(true)
        await s1.passer()
        let ligne = try #require(s.tables["sessions"]?[id])
        #expect(ligne["data"]["ficheId"].chaine == a.id && ligne["data"]["live"] == .bool(false))
        #expect(ligne["data"]["stepTexts"] == .null && ligne["data"]["vElsewhere"] == .bool(true), "le texte des étapes reste ici")
        #expect(s.tables["category_sets"]?["personal:u1"]?["data"]["prefs"]["syncSessions"] == .bool(true), "le réglage suit le compte")
        #expect(b1.historiqueAEnvoyer.isEmpty)

        // Un autre appareil apprend le réglage et reçoit l'historique dans le même passage.
        let (b2, s2) = try await appareil(s)
        await s2.passer()
        #expect(b2.historiqueSuitLeCompte)
        let recue = try #require(b2.historique.first { $0.id == id })
        #expect(recue.coches == b1.historique[0].coches && recue.journal.map(\.id) == b1.historique[0].journal.map(\.id))
        #expect(recue.textesEtapes.isEmpty, "jamais parti")
        await s2.passer()
        #expect(b2.historique.count == 1 && b2.historiqueAEnvoyer.isEmpty, "rien ne revient en écho")

        // Supprimée là-bas : une tombe, et elle disparaît ici.
        b2.supprimerDeLHistorique(id)
        await s2.passer()
        #expect(s.tables["sessions"]?[id]?["deleted_at"].chaine != nil)
        await s1.passer()
        #expect(b1.historique.isEmpty)
        // Le texte d'ici reste ici quand la même session revient.
        #expect(b1.envoi.sessTombes.isEmpty && b2.envoi.sessTombes.isEmpty)
    }

    @Test func laDureeDeLaCorbeilleVientDuServeur() async throws {
        let s = FauxServeur()
        let (b, sy) = try await appareil(s)
        await sy.passer()
        #expect(b.joursCorbeille == 30)
        s.joursCorbeille = 90
        await sy.passer()
        #expect(b.joursCorbeille == 90)
        s.joursCorbeille = 9999
        await sy.passer()
        #expect(b.joursCorbeille == 30, "hors bornes : la valeur par défaut")
    }

    @Test func uneAnnotationVaDUnAppareilALAutre() async throws {
        let s = FauxServeur()
        let (b1, s1) = try await appareil(s)
        var st = EtatAnnotations()
        var x = Annotation(id: "an1", t: "pen", p: 0, c: "rouge", at: 1_800_000_000_000); x.ps = [[10, 10, 20, 20]]
        st.a["an1"] = x; st.d["an1"] = 1_800_000_000_500
        b1.enregistrerAnnotations(st, de: "att1")
        await s1.passer()
        #expect(s.tables["pdf_annotations"]?["an1"]?["att_id"].chaine == "att1")
        #expect(b1.annotations(de: "att1").d.isEmpty, "envoyée : plus rien en attente")

        let (b2, s2) = try await appareil(s)
        await s2.passer()
        #expect(b2.annotations(de: "att1").a["an1"] != nil)
    }

    @Test func leDocumentOuvertSeReleveSeulEtDitCeQuiArrive() async throws {
        let s = FauxServeur()
        let (b1, s1) = try await appareil(s)
        let (b2, s2) = try await appareil(s)
        await s1.passer(); await s2.passer()
        // Un geste d'ici part à la relève, sans attendre le passage complet.
        var st = EtatAnnotations()
        var x = Annotation(id: "an1", t: "pen", p: 0, c: "rouge", at: 1_800_000_000_000); x.ps = [[10, 10, 20, 20]]
        st.a["an1"] = x; st.d["an1"] = 1_800_000_000_500
        b1.enregistrerAnnotations(st, de: "att1")
        let r1 = await s1.releverDocument("att1", envoyer: true)
        #expect(r1?.a == 0 && r1?.r == 0)
        #expect(s.tables["pdf_annotations"]?["an1"] != nil && b1.annotations(de: "att1").d.isEmpty)
        // L'autre appareil relève ce seul document : l'annotation d'un autre compte arrive et se dit.
        s.tables["pdf_annotations"]!["an1"]!.objet.map { o in var o = o; o["owner"] = .string("autre"); s.tables["pdf_annotations"]!["an1"] = .object(o) }
        let avant = b2.calquesRecus["att1"] ?? 0
        let r2 = await s2.releverDocument("att1", envoyer: false)
        #expect(r2?.a == 1 && r2?.r == 0)
        #expect(b2.annotations(de: "att1").a["an1"] != nil && (b2.calquesRecus["att1"] ?? 0) == avant + 1)
        #expect(Annotations.neuvesTexte(r2!.a, r2!.r) == "Une nouvelle annotation sur ce document.")
        // Relevée de nouveau sans rien de neuf : rien ne se dit.
        let r3 = await s2.releverDocument("att1", envoyer: false)
        #expect(r3?.a == 0 && r3?.r == 0)
        // Le même compte, d'un autre appareil : arrive sans un mot.
        var y = Annotation(id: "an2", t: "pen", p: 0, c: "bleu", at: 1_800_000_001_000); y.ps = [[1, 1, 2, 2]]
        var st1 = b1.annotations(de: "att1"); st1.a["an2"] = y; st1.d["an2"] = 1_800_000_001_500
        b1.enregistrerAnnotations(st1, de: "att1")
        _ = await s1.releverDocument("att1", envoyer: true)
        s.tables["pdf_annotations"]!["an2"]!.objet.map { o in var o = o; o["owner"] = .string("u1"); s.tables["pdf_annotations"]!["an2"] = .object(o) }
        let r4 = await s2.releverDocument("att1", envoyer: false)
        #expect(r4?.a == 0 && b2.annotations(de: "att1").a["an2"] != nil)
    }

    @Test func unComptePasEncoreValide() async throws {
        let s = FauxServeur(); s.statut = "pending"
        let (b, sy) = try await appareil(s)
        var a = Aide.vierge(); a.commun.titre = "x"; b.enregistrer(a)
        await sy.passer()
        #expect(sy.etat == .enAttente && s.tables["cognitive_aids"]!.isEmpty)
    }

    @Test func horsLigneLaSynchroAttendEtLeDit() async throws {
        let s = FauxServeur()
        let (b, sy) = try await appareil(s)
        var a = Aide.vierge(); a.commun.titre = "x"; b.enregistrer(a)
        s.horsLigne = true
        await sy.passer()
        guard case .erreur(let p) = sy.etat else { Issue.record("état \(sy.etat)"); return }
        #expect(p.titre == "Serveur injoignable" && b.aEnvoyer.contains { $0.id == a.id })
    }
}

@Suite("Espaces par compte") @MainActor struct EspacesTests {
    /// A2102 : l'app tuée pendant l'adoption (un fichier passé sur deux) ; au lancement suivant, le reste suit.
    @Test func lAdoptionInterrompueReprend() throws {
        let fm = FileManager.default, racine = fm.temporaryDirectory.appendingPathComponent("adopte-" + UUID().uuidString)
        defer { try? fm.removeItem(at: racine) }
        let route = Espaces.dossier("u1", racine: racine).appendingPathExtension("en-cours")
        try fm.createDirectory(at: route, withIntermediateDirectories: true)
        try Data("a".utf8).write(to: route.appendingPathComponent("aides.json"))
        try Data("p".utf8).write(to: racine.appendingPathComponent("protocoles.json"))
        #expect(Espaces.preparer("u1", racine: racine))
        #expect(try Set(fm.contentsOfDirectory(atPath: Espaces.dossier("u1", racine: racine).path)) == ["aides.json", "protocoles.json"])
        #expect(!fm.fileExists(atPath: route.path) && !fm.fileExists(atPath: racine.appendingPathComponent("protocoles.json").path))
    }
    @Test func laPremiereConnexionAdopteLesDonneesSansCompte() {
        let racine = dossierNeuf()
        let b = Bibliotheque(dossier: Espaces.dossier(nil, racine: racine))
        var a = Aide.vierge(); a.commun.titre = "Faite sans compte"; b.enregistrer(a)
        #expect(Espaces.preparer("u1", racine: racine))
        let u1 = Bibliotheque(dossier: Espaces.dossier("u1", racine: racine))
        #expect(u1.aide(a.id)?.commun.titre == "Faite sans compte")
        #expect(Bibliotheque(dossier: Espaces.dossier(nil, racine: racine)).aide(a.id) == nil, "l'espace sans compte est vidé")
        // Un autre compte ensuite : un espace neuf, rien de u1.
        Espaces.preparer("u2", racine: racine)
        #expect(Bibliotheque(dossier: Espaces.dossier("u2", racine: racine)).aide(a.id) == nil)
        // Reconnexion de u1 : rien ne bouge.
        #expect(!Espaces.preparer("u1", racine: racine))
        #expect(Espaces.dossier("../x", racine: racine) == racine, "un identifiant n'est jamais un chemin")
    }

    /// Le compte change pendant une session (refusé par le serveur, ou connecté dans Moi), puis l'app est fermée : la
    /// session vive attend dans l'espace d'avant, et l'app rouverte n'en montrait rien (ni minuteurs, ni alarmes).
    @Test(arguments: [("u1", nil), (nil, "u1")] as [(String?, String?)])
    func uneSessionViveRouvreSonEspace(_ cas: (avant: String?, apres: String?)) {
        let racine = dossierNeuf()
        Espaces.preparer("u1", racine: racine)   // le compte a déjà servi ici
        let b = Bibliotheque(dossier: Espaces.dossier(cas.avant, racine: racine))
        var a = Aide.vierge(); a.commun.titre = "x"; b.enregistrer(a)
        let s = b.demarrer(b.aide(a.id)!)
        let r = Bibliotheque(dossier: Espaces.aOuvrir(cas.apres, dernier: cas.avant ?? "", racine: racine))
        #expect(r.sessions[a.id]?.id == s.id)
        // La session finie, ou un dernier espace inconnu : l'espace du compte.
        r.terminer(b.aide(a.id)!)
        #expect(Espaces.aOuvrir(cas.apres, dernier: cas.avant ?? "", racine: racine) == Espaces.dossier(cas.apres, racine: racine))
        #expect(Espaces.aOuvrir(cas.apres, dernier: nil, racine: racine) == Espaces.dossier(cas.apres, racine: racine))
    }
}

// MARK: - Une préférence posée avant le premier document du compte (relecture, sonde des préférences)

@Suite("Synchro · préférences avant le premier document") @MainActor struct PreferencesAvantSynchroTests {
    private func docCompte(_ s: FauxServeur) {
        let doc: JSON = ["categories": [["id": "c1", "name": "Réanimation", "color": "#123456"]], "favs": ["f1"],
                         "colls": [["id": "k1", "name": "Garde", "ids": ["f1"]]], "prefs": ["zoom": 115]]
        s.tables["category_sets", default: [:]]["personal:u1"] = ["scope_key": "personal:u1", "owner": "u1", "library_id": .null,
            "updated_at": .string(Horodatage.iso(Date.now.timeIntervalSince1970 * 1000 - 3_600_000)), "data": doc]
    }

    private func verifier(_ s: FauxServeur, _ b: Bibliotheque) {
        let d = s.tables["category_sets"]?["personal:u1"]?["data"] ?? .null
        #expect(d["categories"].tableau?.contains { $0["id"] == "c1" } == true, "catégories du compte écrasées : \(d)")
        #expect(d["colls"].tableau?.isEmpty == false, "collections du compte écrasées")
        #expect(d["prefs"]["zoom"].nombre == 115, "préférences du compte écrasées")
        #expect(d["prefs"]["theme"].chaine == "dark", "le thème choisi ici n'est pas parti")
        #expect(b.categories.contains { $0.id == "c1" })
        #expect(b.theme == "dark" && b.zoom == 115)
    }

    @Test func unThemeChoisiAvantLaPremiereSynchroNEffaceRien() async throws {
        let s = FauxServeur()
        let (b, sy) = try await SynchroDeuxAppareilsTests().appareil(s)
        docCompte(s)
        b.poserPreference("theme", "dark")
        #expect(b.theme == "dark")
        await sy.passer()
        verifier(s, b)
    }

    @Test func unThemeChoisiSansCompteRejointLeCompte() async throws {
        let s = FauxServeur()
        docCompte(s)
        let b = Bibliotheque(dossier: dossierNeuf())
        b.poserPreference("theme", "dark")
        // relu après un redémarrage : la préférence en attente survit
        let b2 = Bibliotheque(dossier: b.dossier)
        #expect(b2.theme == "dark")
        let k = Compte(transport: s, coffre: CoffreMemoire())
        try await k.verifierCode("v@exemple.fr", "12345678")
        let sy = Synchronisation(compte: k, bibliotheque: b2)
        await sy.passer()
        verifier(s, b2)
    }
}
