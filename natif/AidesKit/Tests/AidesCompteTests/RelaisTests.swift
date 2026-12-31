import Foundation
import Testing
import AidesModele
import AidesMoteur
import AidesBibliotheque
@testable import AidesCompte

/// Un faux relais : les fonctions `share_*` du schéma, réduites à ce qu'elles garantissent (code consommé, secret par
/// participant, liste blanche des charges, genres permis par rôle, numéros alloués à tout le lot, empreinte du flux).
final class FauxRelais: Transport, @unchecked Sendable {
    private let verrou = NSLock()
    struct Part { var id: String; var secret: String?; var role: String; var hote: Bool; var label: String; var retire = false; var vu: Double = 0 }
    var fiche: JSON = .null
    var code: String?
    var statut = "active"
    var parts: [Part] = []
    var evs: [JSON] = []
    var dernier = 0
    var horloge: Double = 1_800_000_000_000
    var horsLigne = false
    var poussees: [JSON] = []

    func envoyer(_ r: Requete, a serveur: Serveur) async throws -> Reponse {
        if verrou.withLock({ horsLigne }) { throw ErreurServeur(statut: nil, message: "hors ligne") }
        return verrou.withLock { traiter(r) }
    }
    func rep(_ j: JSON) -> Reponse { Reponse(statut: 200, corps: j.ecrire()) }
    /// Une horloge qui avance : figée, le décalage mesuré par les clients glisserait avec le temps de l'essai.
    var vive = false
    var maintenant0: Double { vive ? Date.now.timeIntervalSince1970 * 1000 : horloge }
    var maintenant: JSON { .string(Horodatage.iso(maintenant0)) }

    func qui(_ c: JSON) -> Int? {
        if let s = c["p_secret"].chaine { return parts.firstIndex { $0.secret == s } }
        return parts.firstIndex { $0.hote }
    }

    func traiter(_ r: Requete) -> Reponse {
        let c = r.corps.flatMap(JSON.lire) ?? .null
        if r.methode == "PATCH" {
            if r.chemin.contains("shared_sessions") { statut = c["status"].chaine ?? statut }
            if r.chemin.contains("session_participants"), let p = r.chemin.components(separatedBy: "participant=eq.").last,
               let i = parts.firstIndex(where: { $0.id == p }) {
                if let r = c["role"].chaine { parts[i].role = r }
                if c["revoked_at"].chaine != nil { parts[i].retire = true }
            }
            return rep([])
        }
        switch r.chemin.replacingOccurrences(of: "/rest/v1/rpc/", with: "") {
        case "share_open":
            fiche = Relais.projection(c["p_fiche_snap"])
            if fiche["status"].chaine == "draft" { return rep(["ok": false, "err": "draft"]) }
            code = "ABCD2345"
            parts = [Part(id: "p-hote", secret: nil, role: "lead", hote: true, label: "Hôte")]
            return rep(["ok": true, "share": c["p_id"], "code": .string(code!), "join_open_until": .string(Horodatage.iso(horloge + 120_000)),
                        "expires_at": .string(Horodatage.iso(horloge + 3 * 3_600_000)), "server_time": maintenant])
        case "share_join":
            guard let k = c["p_code"].chaine, k == code else { return rep(["ok": false, "err": "refused"]) }
            code = nil
            let p = Part(id: "p\(parts.count)", secret: "secret-\(parts.count)-0123456789", role: "scribe", hote: false, label: c["p_label"].chaine ?? "Invité")
            parts.append(p)
            return rep(["ok": true, "share": "sh", "me": .string(p.id), "secret": .string(p.secret!), "role": "scribe", "fiche": fiche,
                        "since": 0, "expires_at": .string(Horodatage.iso(horloge + 3 * 3_600_000)), "server_time": maintenant])
        case "share_push":
            guard let i = qui(c) else { return rep(["ok": false, "err": "refused"]) }
            if parts[i].retire { return rep(["ok": false, "err": "revoked", "status": "revoked"]) }
            guard statut == "active" else { return rep(["ok": false, "err": .string(statut), "status": .string(statut)]) }
            let lot = c["p_events"].tableau ?? []
            let base = dernier; dernier += lot.count
            var ok = 0
            for (n, e) in lot.enumerated() {
                let kind = e["kind"].chaine ?? ""
                guard parts[i].hote || Partage.peut(parts[i].role, kind) else { continue }
                if evs.contains(where: { $0["id"] == e["event_id"] }) { continue }   // `on conflict (share_id, event_id) do nothing`
                poussees.append(e)
                evs.append(["seq": .number(Double(base + n + 1)), "id": e["event_id"], "actor": .string(parts[i].id), "kind": .string(kind),
                            "payload": Partage.amputer(e["payload"]), "ts": e["ts"]])
                ok += 1
            }
            return rep(["ok": true, "accepted": .number(Double(ok)), "seq": .number(Double(dernier)), "status": "active", "server_time": maintenant])
        case "share_pull":
            guard let i = qui(c) else { return rep(["ok": false, "err": "refused"]) }
            let st = parts[i].retire ? "revoked" : statut
            parts[i].vu = maintenant0
            let since = Int(c["p_since"].nombre ?? 0)
            let ev = parts[i].retire ? [] : evs.filter { Int($0["seq"].nombre!) > since }
            let flux = Hachage.sha256Hex(evs.map { "\(Int($0["seq"].nombre!)):\($0["id"].chaine!)" }.joined(separator: ","))
            let o: JSON = ["ok": true, "status": .string(st), "role": .string(parts[i].role), "me": .string(parts[i].id), "owner": .bool(parts[i].hote),
                        "events": .array(ev), "seq": .number(Double(dernier)), "n_events": .number(Double(evs.count)), "stream": .string(flux),
                        "participants": .array(parts.map { ["id": .string($0.id), "label": .string($0.label), "role": .string($0.role), "owner": .bool($0.hote),
                                                            "seen": .string(Horodatage.iso($0.vu)), "revoked": .bool($0.retire), "detached": false] }),
                        "server_time": maintenant]
            return rep(o.ajoutant(since == 0 && !parts[i].hote ? ["fiche": fiche] : [:]))
        default: return rep(["ok": false, "err": "refused"])
        }
    }
}

private extension JSON {
    func ajoutant(_ o: [String: JSON]) -> JSON { .object((objet ?? [:]).merging(o) { _, b in b }) }
}

@Suite("Partage · le relais") @MainActor struct RelaisTests {
    let acr = Exemples.aides().first { $0.commun.code == "ACR" }!
    let t0 = Date(timeIntervalSince1970: 1_800_000_000)

    @Test func sha256() {
        #expect(Hachage.sha256Hex("abc") == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
        #expect(Hachage.sha256Hex("") == "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855")
        #expect(Hachage.sha256Hex(String(repeating: "a", count: 1000)) == "41edece42d63e8d9bf515a9ba6932e1c20cbc9f5a5d134645adb5db1b9737ea3")
    }

    @Test func horlogeDeCristian() {
        // Deux mesures rapides (aller-retour 100 ms, serveur en avance de 5 s), une lente écartée.
        let m: [(t0: Double, t1: Double, srv: Double)] = [(1000, 1100, 6050), (2000, 2100, 7050), (3000, 4000, 99999)]
        #expect(Relais.decalage(m) == 5000)
        #expect(Relais.decalage([(0, 900, 5)]) == nil)
    }

    @Test func laFicheQuiPartNePorteNiImageNiInfoLocale() {
        let p = Relais.projection(["id": "a", "title": "T", "localInfo": "06 00", "images": [], "blocks": [["id": "b", "image": "data:x", "title": "B"]]])
        #expect(p["localInfo"].estNul && p["images"].estNul)
        #expect(p["blocks"].tableau?.first?["image"].estNul == true && p["title"].chaine == "T")
    }

    @Test func unHoteEtUnInviteSeVoient() async throws {
        let srv = FauxRelais()
        let hote = Relais(compte: Compte(transport: srv, coffre: CoffreMemoire()))
        let invite = Relais(compte: Compte(transport: srv, coffre: CoffreMemoire()))
        var s = Session(aide: acr, debut: t0)
        let aideJSON: JSON = ["id": .string(acr.id), "title": .string(acr.titre), "status": "valid", "localInfo": "06 12"]
        try await hote.heberger(session: s, aide: aideJSON)
        #expect(hote.mode == .hote && hote.code == "ABCD2345")
        #expect(srv.fiche["localInfo"].estNul, "la liste blanche de la fiche")

        // Un code mal saisi ne part pas ; le bon fait entrer, une fois.
        await #expect(throws: Relais.Refus.self) { try await invite.rejoindre(code: "ABCD-0000", role: "Médecin") }
        try await invite.rejoindre(code: "abcd-2345", role: "Médecin")
        #expect(invite.mode == .invite && invite.role == "scribe" && invite.fiche?["title"].chaine == acr.titre)
        let tiers = Relais(compte: Compte(transport: srv, coffre: CoffreMemoire()))
        await #expect(throws: Relais.Refus.self) { try await tiers.rejoindre(code: "ABCD2345", role: "IADE") }

        // L'hôte coche, compte, note un repère libre : tout part par différence, sauf le texte.
        hote.emettre(session: s)
        _ = s.basculer(0, aide: acr, t: t0.addingTimeInterval(5))
        if let c = acr.compteurs.first { s.incrementer(c.id, aide: acr, t: t0.addingTimeInterval(6)) }
        s.horodater("Patient 3e étage", t: t0.addingTimeInterval(7))
        hote.emettre(session: s)
        await hote.cycle()
        #expect(hote.file.isEmpty && hote.codePrisPar == "Médecin", "le code est mort dès que quelqu'un entre")
        #expect(!String(decoding: JSON.array(srv.poussees).ecrire(), as: UTF8.self).contains("étage"), "règle 15")

        var recus: [Partage.EvenementFil] = []
        invite.surEvenements = { recus += $0 }
        await invite.cycle()
        let pli = try #require(invite.pli)
        #expect(pli.checked == s.coches && pli.counters == PliPartage(session: s).counters && !recus.isEmpty)
        var miroir = Session(aide: acr, debut: t0.addingTimeInterval(30))
        miroir.appliquer(pli)
        #expect(miroir.coches == s.coches && miroir.journal.count == s.journal.count && miroir.debut == s.debut)

        // L'invité (scribe) coche ; décocher lui est refusé, et le refus le déclare faux plutôt que muet.
        var raison = ""
        invite.surDivergence = { raison = $0 }
        #expect(invite.emettre("check", ["k": .string("1:\(acr.depart!):1")]))
        #expect(!invite.emettre("uncheck", ["k": .string("1:\(acr.depart!):0")]) && raison == "geste refusé")
        await invite.cycle()
        await hote.cycle()
        #expect(srv.evs.contains { $0["kind"].chaine == "check" && $0["payload"]["k"].chaine == "1:" + acr.depart! + ":1" })
    }

    @Test func uneEmpreinteFausseRefaitLeMiroir() async throws {
        let srv = FauxRelais()
        let hote = Relais(compte: Compte(transport: srv, coffre: CoffreMemoire()))
        let invite = Relais(compte: Compte(transport: srv, coffre: CoffreMemoire()))
        try await hote.heberger(session: Session(aide: acr, debut: t0), aide: ["id": .string(acr.id), "title": "T"])
        try await invite.rejoindre(code: "ABCD2345", role: "IADE")
        hote.emettre("check", ["k": "1:b:0"]); await hote.cycle()
        await invite.cycle()
        #expect(invite.pli?.checked == ["1:b:0"])
        // Le serveur réécrit un évènement déjà lu : même compte, flux différent.
        var o = srv.evs[0].objet!; o["id"] = "autre"; srv.evs[0] = .object(o)
        var raison = ""
        invite.surDivergence = { raison = $0 }
        await invite.cycle()
        #expect(raison == "empreinte" && invite.curseur == 0)
        await invite.cycle()
        #expect(invite.pli?.checked == ["1:b:0"], "refait de zéro")
    }

    @Test func horsLigneRienNeSePerd() async throws {
        let srv = FauxRelais()
        let hote = Relais(compte: Compte(transport: srv, coffre: CoffreMemoire()))
        try await hote.heberger(session: Session(aide: acr, debut: t0), aide: ["id": .string(acr.id), "title": "T"])
        srv.horsLigne = true
        hote.emettre("check", ["k": "1:b:0", "label": "texte libre"])
        await hote.cycle()
        #expect(hote.file.count == 1 && hote.echecs == 1)
        #expect(hote.file[0]["payload"]["label"].estNul, "amputé dès la file")
        srv.horsLigne = false
        await hote.cycle()
        #expect(hote.file.isEmpty && srv.evs.count == 1 && hote.echecs == 0)
        await hote.retirer("p-x"); await hote.terminer()
        #expect(srv.statut == "ended" && hote.mode == .off)
    }
}

@Suite("Partage · le tour branché sur la bibliothèque") @MainActor struct RelaisTourTests {
    @Test func unInviteCocheEtLHoteLeVoit() async throws {
        let srv = FauxRelais()
        let bh = Bibliotheque(dossier: dossierNeuf()), bi = Bibliotheque(dossier: dossierNeuf())
        let acr = try #require(bh.aides.first { $0.commun.code == "ACR" })
        _ = bh.demarrer(acr)
        let hote = Relais(compte: Compte(transport: srv, coffre: CoffreMemoire()))
        let invite = Relais(compte: Compte(transport: srv, coffre: CoffreMemoire()))
        try await hote.heberger(session: bh.session(pour: acr)!, aide: acr.json)
        try await invite.rejoindre(code: hote.code!, role: "Infirmier·e")
        // L'invité monte le miroir dans SA bibliothèque (l'aide reçue, passée par la migration).
        let recue = Migration.aide(try #require(invite.fiche))
        bi.enregistrer(recue); _ = bi.demarrer(recue)

        bh.modifier(acr) { _ = $0.basculer(0, aide: acr, t: .now) }
        await hote.tour(bh)
        await invite.tour(bi)
        #expect(bi.session(pour: recue)?.coches == bh.session(pour: acr)?.coches)

        // L'invité coche la 2ᵉ étape : elle arrive chez l'hôte, et rien ne revient en écho.
        bi.modifier(recue) { _ = $0.basculer(1, aide: recue, t: .now) }
        let avant = srv.evs.count
        await invite.tour(bi)
        await hote.tour(bh)
        #expect(bh.session(pour: acr)?.coches == bi.session(pour: recue)?.coches)
        #expect(bh.session(pour: acr)!.coches.count == 2)
        await hote.tour(bh)
        await invite.tour(bi)
        #expect(srv.evs.count == avant + 1, "un seul geste, aucun écho")

        // La session de l'hôte se termine : le partage aussi.
        bh.terminer(acr)
        await hote.tour(bh)
        #expect(hote.mode == .off && srv.statut == "ended")
        await invite.tour(bi)
        #expect(invite.statut == "ended")
    }

    /// A2105 : l'app de l'hôte est tuée en plein partage. Ses invités lisaient « En direct » sur un écran que plus personne
    /// n'alimentait, jusqu'à l'expiration. Ils voient son silence ; relancée, l'app reprend SON partage, chaque écran se
    /// recale, et les gestes faits par un invité pendant la panne arrivent.
    @Test func lAppDeLHoteTueeReprendSonPartage() async throws {
        let srv = FauxRelais()
        let dh = dossierNeuf()
        var bh = Bibliotheque(dossier: dh); let bi = Bibliotheque(dossier: dossierNeuf())
        let acr = try #require(bh.aides.first { $0.commun.code == "ACR" })
        _ = bh.demarrer(acr)
        var hote = Relais(compte: Compte(transport: srv, coffre: CoffreMemoire()))
        let invite = Relais(compte: Compte(transport: srv, coffre: CoffreMemoire()))
        var h = srv.horloge
        hote.horloge = { h }; invite.horloge = { h }
        try await hote.heberger(session: bh.session(pour: acr)!, aide: acr.json)
        try await invite.rejoindre(code: hote.code!, role: "IADE")
        let recue = Migration.aide(try #require(invite.fiche))
        bi.enregistrer(recue); _ = bi.demarrer(recue)
        bh.modifier(acr) { _ = $0.basculer(0, aide: acr, t: .now) }
        await hote.tour(bh); await invite.tour(bi)
        #expect(!invite.hoteSilencieux)
        let billet = try #require(hote.billetHote)

        // Tuée ici. L'hôte a coché une étape qui n'est jamais partie ; l'invité en coche une autre.
        bh.modifier(acr) { _ = $0.basculer(2, aide: acr, t: .now) }
        bi.modifier(recue) { _ = $0.basculer(1, aide: recue, t: .now) }
        h += 60_000; srv.horloge = h
        await invite.tour(bi)
        #expect(invite.statut == "active" && !invite.perime && invite.hoteSilencieux, "le serveur répond, l'hôte s'est tu")

        // Relancée : l'app reprend son partage sans un geste.
        bh = Bibliotheque(dossier: dh)
        hote = Relais(compte: Compte(transport: srv, coffre: CoffreMemoire())); hote.horloge = { h }
        let repris = await hote.reprendreHote(billet, bh)
        #expect(repris == .repris && hote.mode == .hote)
        await hote.tour(bh); await invite.tour(bi); await hote.tour(bh)
        #expect(bh.session(pour: acr)?.coches.count == 3 && bi.session(pour: recue)?.coches == bh.session(pour: acr)?.coches)
        #expect(!invite.hoteSilencieux)
        let n = srv.evs.count
        await hote.tour(bh); await invite.tour(bi); await hote.tour(bh)
        #expect(srv.evs.count == n, "aucun écho")

        // La session close avant la reprise : le partage se ferme, personne ne suit une session qui n'existe plus.
        bh.terminer(acr)
        let autre = Relais(compte: Compte(transport: srv, coffre: CoffreMemoire()))
        let mort = await autre.reprendreHote(billet, bh)
        #expect(mort == .fini && srv.statut == "ended")
    }

    /// A2105 : hors réseau, la reprise attend ; l'invité tué reprend le fil avec son billet, sans nouveau code.
    @Test func lAppDeLInviteTueeReprendLeFil() async throws {
        let srv = FauxRelais()
        let bh = Bibliotheque(dossier: dossierNeuf())
        let acr = try #require(bh.aides.first { $0.commun.code == "ACR" })
        _ = bh.demarrer(acr)
        let hote = Relais(compte: Compte(transport: srv, coffre: CoffreMemoire()))
        try await hote.heberger(session: bh.session(pour: acr)!, aide: acr.json)
        let premier = Relais(compte: Compte(transport: srv, coffre: CoffreMemoire()))
        try await premier.rejoindre(code: hote.code!, role: "IADE")
        bh.modifier(acr) { _ = $0.basculer(0, aide: acr, t: .now) }
        await hote.tour(bh)
        let billet = try #require(premier.billet)
        #expect(!String(decoding: billet.ecrire(), as: UTF8.self).contains("Adrénaline"), "aucune donnée clinique dans le billet")
        let relance = Relais(compte: Compte(transport: srv, coffre: CoffreMemoire()))
        srv.horsLigne = true
        let sansReseau = await relance.reprendre(billet)
        #expect(sansReseau == .plusTard && relance.mode == .off)
        srv.horsLigne = false
        let repris = await relance.reprendre(billet)
        #expect(repris == .repris && relance.mode == .invite)
        let recue = Migration.aide(try #require(relance.fiche))
        let bi = Bibliotheque(dossier: dossierNeuf()); bi.enregistrer(recue); _ = bi.demarrer(recue)
        await relance.tour(bi)
        #expect(bi.session(pour: recue)?.coches == bh.session(pour: acr)?.coches)
        await hote.terminer()
        let apres = Relais(compte: Compte(transport: srv, coffre: CoffreMemoire()))
        let fini = await apres.reprendre(billet)
        #expect(fini == .fini && apres.mode == .off)
    }

    /// A2105 : rejoindre quelqu'un pendant qu'on partage sa propre session l'abandonnait, sans le dire à ceux qui la suivaient.
    @Test func onNeRejointPasEnPartageant() async throws {
        let srv = FauxRelais()
        let bh = Bibliotheque(dossier: dossierNeuf())
        let acr = try #require(bh.aides.first { $0.commun.code == "ACR" })
        let hote = Relais(compte: Compte(transport: srv, coffre: CoffreMemoire()))
        try await hote.heberger(session: bh.demarrer(acr), aide: acr.json)
        await #expect(throws: Relais.Refus.raison("deja")) { try await hote.rejoindre(code: "ABCD2345", role: "IADE") }
        #expect(hote.mode == .hote && srv.code != nil, "le code n'est pas brûlé")
    }

    @Test func laMainSePasseEnTroisTemps() async throws {
        let srv = FauxRelais()
        let bh = Bibliotheque(dossier: dossierNeuf()), bi = Bibliotheque(dossier: dossierNeuf())
        let acr = try #require(bh.aides.first { $0.commun.code == "ACR" })
        _ = bh.demarrer(acr)
        let hote = Relais(compte: Compte(transport: srv, coffre: CoffreMemoire()))
        let invite = Relais(compte: Compte(transport: srv, coffre: CoffreMemoire()))
        try await hote.heberger(session: bh.session(pour: acr)!, aide: acr.json)
        try await invite.rejoindre(code: hote.code!, role: "IDE")
        let recue = Migration.aide(try #require(invite.fiche))
        bi.enregistrer(recue); _ = bi.demarrer(recue)
        await hote.tour(bh); await invite.tour(bi)
        #expect(invite.role == "scribe" && !invite.prendreMain(), "rien à prendre tant que rien n'est offert")
        #expect(!invite.peutEcrire("uncheck"))

        // 1. L'hôte propose : rien ne change de rôle, l'invité voit l'offre.
        let pid = try #require(invite.moi)
        #expect(hote.proposerMain(pid) && hote.mainProposeeA == pid)
        await hote.tour(bh); await invite.tour(bi)
        #expect(invite.mainOfferte && invite.role == "scribe")

        // 2. L'invité prend : il ne s'accorde rien.
        #expect(invite.prendreMain() && !invite.mainOfferte)
        await invite.tour(bi)
        #expect(invite.role == "scribe")

        // 3. L'hôte inscrit (rétrograde d'abord, promeut ensuite) ; le rôle vient de la lecture suivante.
        await hote.tour(bh)
        #expect(hote.role == "scribe" && hote.mainProposeeA == nil)
        #expect(srv.parts.first { $0.hote }?.role == "scribe" && srv.parts.first { $0.id == pid }?.role == "lead")
        await invite.tour(bi)
        #expect(invite.role == "lead" && invite.peutEcrire("uncheck"))
        #expect(hote.peutEcrire("uncheck"), "l'hôte écrit toujours, même après avoir passé la main (A714)")
    }
}
