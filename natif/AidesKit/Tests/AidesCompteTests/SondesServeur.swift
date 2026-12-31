import Foundation
import Testing
import AidesModele
import AidesMoteur
@testable import AidesBibliotheque
@testable import AidesCompte

/// L'APP DEVANT LE VRAI SCHÉMA (A2085). `natif/outils/serveur/serveur.mjs` joue `supabase/schema.sql` dans un Postgres local :
/// politiques, déclencheurs, bornes et fonctions sont celles du serveur, plus des copies écrites à la main.
///   SERVEUR_ESSAI=http://localhost:8770 swift test --filter SondesServeur
let serveurEssai = ProcessInfo.processInfo.environment["SERVEUR_ESSAI"].flatMap(URL.init(string:))

@MainActor @Suite("Devant le vrai schéma", .serialized, .enabled(if: serveurEssai != nil)) struct SondesServeur {
    static let s = Serveur(url: serveurEssai ?? URL(string: "http://localhost")!, cle: "cle")

    @discardableResult func essai(_ p: String, _ j: JSON = .null) async throws -> JSON {
        let r = try await TransportSonde().envoyer(Requete(methode: "POST", chemin: "/essai/" + p, corps: j == .null ? nil : j.ecrire(), entetes: ["Content-Type": "application/json"]), a: Self.s)
        #expect(r.statut == 200, "\(p) : \(String(decoding: r.corps, as: UTF8.self))")
        return r.json ?? .null
    }
    @discardableResult func sql(_ q: String) async throws -> [JSON] { try await essai("sql", ["q": .string(q)]).tableau ?? [] }
    /// Les refus du serveur depuis la dernière lecture : une app qui va bien n'en reçoit aucun.
    func refus(_ ou: String, sauf: String = "\u{1}") async throws {
        let L = (try await essai("journal").tableau ?? []).filter { ($0.tableau?.count ?? 0) > 4 && !$0.tableau![1].chaine!.contains(sauf) }
        #expect(L.isEmpty, "\(ou) : \(L.map { String(decoding: $0.ecrire(), as: UTF8.self) })")
    }

    @MainActor final class Poste {
        let k: Compte, b: Bibliotheque, sy: Synchro_
        typealias Synchro_ = Synchronisation
        init(_ email: String) async throws {
            k = Compte(serveur: SondesServeur.s, transport: TransportSonde(), coffre: CoffreMemoire())
            b = Bibliotheque(dossier: FileManager.default.temporaryDirectory.appendingPathComponent("srv-" + UUID().uuidString))
            sy = Synchronisation(compte: k, bibliotheque: b)
            try await k.envoyerCode(email); try await k.verifierCode(email, "12345678")
        }
        func passer(_ n: Int = 1) async { for _ in 0..<n { await sy.passer() } }
    }
    func neuf() async throws {
        try await essai("vide")
        try await essai("comptes", [["email": "chef@essai.fr", "statut": "approved", "admin": true], ["email": "ana@essai.fr", "statut": "approved"], ["email": "leo@essai.fr", "statut": "approved"]])
    }
    func aJour(_ p: Poste, _ ou: String) { if case .erreur(let e) = p.sy.etat { Issue.record("\(ou) : \(e.titre) \(e.technique)") } }

    @Test func unCodeFauxSeDit() async throws {
        try await essai("vide")
        let k = Compte(serveur: Self.s, transport: TransportSonde(), coffre: CoffreMemoire())
        try await k.envoyerCode("neuf@essai.fr")
        await #expect(throws: ErreurServeur.self) { try await k.verifierCode("neuf@essai.fr", "00000000") }
        #expect(!k.connecte)
        // Un compte neuf, sur une instance qui n'exige pas de validation puis qui l'exige.
        let p = try await Poste("neuf@essai.fr"); await p.passer(); aJour(p, "neuf")
    }

    /// Chaque nature écrite sur un appareil arrive sur l'autre, puis une modification, puis une suppression.
    @Test func chaqueNatureVaEtVient() async throws {
        try await neuf()
        let a = try await Poste("ana@essai.fr"), z = try await Poste("ana@essai.fr")
        await a.passer(2); await z.passer(2); aJour(a, "a"); aJour(z, "z"); try await refus("départ")
        a.b.suivreHistorique(true); let cat = a.b.creerCategorie("Cœur")!
        var x = Aide.vierge(id: "x1"); x.commun.titre = "Aide « d'été » — 100 %"; x.commun.categorie = cat.id; x.blocs[0].titre = "Bloc"
        guard case .success(let pdf) = a.b.joindreDocument(Data("%PDF-1.4 essai".utf8), nom: "a.pdf", deja: 0) else { Issue.record("pdf"); return }
        x.commun.documents = [pdf]; a.b.enregistrer(x)
        var p = Protocole.vierge(id: "p1"); p.commun.titre = "Protocole"; p.texte = "Texte"
        let im = p.ajouterImage("data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==", l: 1, h: 1)
        #expect(im != nil); a.b.enregistrer(p)
        a.b.ecrireNote("x1", "ma note"); a.b.ajouterTache(ElementSuivi(ent: "x1", corps: "ma tâche"))
        _ = a.b.creerCollection("Garde", ids: ["x1", "p1"]); _ = a.b.basculerEpingle("x1")
        _ = a.b.demarrer(a.b.aide("x1")!); a.b.modifier(a.b.aide("x1")!) { $0.horodater("geste", t: .now) }; a.b.terminer(a.b.aide("x1")!)
        await a.passer(2); aJour(a, "a envoie"); try await refus("a envoie")
        await z.passer(2); aJour(z, "z reçoit"); try await refus("z reçoit")
        #expect(z.b.aide("x1")?.commun.titre == x.commun.titre)
        #expect(z.b.categorie(z.b.aide("x1")?.commun.categorie ?? "")?.nom == "Cœur")
        #expect(z.b.document(pdf.id) != nil, "le PDF arrive")
        #expect(z.b.protocole("p1")?.commun.images.first?.donnees.hasPrefix("data:image/png") == true, "l'image arrive")
        #expect(z.b.notePerso("x1") == "ma note" && z.b.suivi.map(\.corps) == ["ma tâche"])
        #expect(z.b.collections.first?.ids == ["x1", "p1"] && z.b.estEpingle("x1"))
        #expect(z.b.historique.count == 1, "la session arrive")
        z.b.basculerFait(z.b.suivi[0].id); var y = z.b.aide("x1")!; y.commun.titre = "Changée"; y.commun.modifieLe = Date.now.timeIntervalSince1970 * 1000; z.b.enregistrer(y); z.b.supprimer(["p1"]); z.b.ecrireNote("x1", "autre")
        await z.passer(2)
        await a.passer(2); aJour(a, "retour"); try await refus("retour")
        #expect(a.b.aide("x1")?.commun.titre == "Changée" && a.b.suivi.first?.ouverte == false && a.b.notePerso("x1") == "autre")
        #expect(a.b.protocole("p1")?.commun.supprimeLe != nil)
        _ = a.b.restaurer("p1"); a.b.supprimerSuivi(a.b.suivi[0].id); a.b.supprimerDeLHistorique(a.b.historique[0].id)
        await a.passer(2); await z.passer(2); try await refus("fin")
        #expect(z.b.protocole("p1")?.commun.supprimeLe == nil && z.b.suivi.isEmpty && z.b.historique.isEmpty)
    }

    /// Un document monte en 80 s ; l'autre appareil passe toutes les 60 s et reçoit l'aide avant lui. Il l'aura au passage
    /// d'après, pas une demi-heure plus tard.
    @Test func unDocumentEncoreEnRouteArriveAuPassageSuivant() async throws {
        try await neuf()
        let a = try await Poste("ana@essai.fr"), z = try await Poste("ana@essai.fr")
        await a.passer(); await z.passer()
        var x = Aide.vierge(id: "x1"); x.commun.titre = "Avec un document"
        guard case .success(let pdf) = a.b.joindreDocument(Data("%PDF-1.4 essai".utf8), nom: "a.pdf", deja: 0) else { Issue.record("pdf"); return }
        x.commun.documents = [pdf]; a.b.enregistrer(x)
        try await essai("panne", ["motif": "/object/attachments/", "methode": "POST", "fois": 1])
        await a.passer(); await z.passer()
        #expect(z.b.aide("x1") != nil && z.b.document(pdf.id) == nil, "l'aide avant son document")
        await a.passer(2)
        z.k.horloge = { Date.now.timeIntervalSince1970 + 60 }
        await z.passer()
        #expect(z.b.document(pdf.id) != nil, "le document, une minute après")
        // Le répit s'allonge : introuvable pour de bon, un fichier n'est plus demandé à chaque passage ; à la main, si.
        try await sql("delete from storage.objects where name like '%\(pdf.id)%'")
        let y = try await Poste("ana@essai.fr")
        func demandes() async throws -> Int { (try await essai("journal").tableau ?? []).filter { String(decoding: $0.ecrire(), as: UTF8.self).contains(pdf.id) }.count }
        await y.passer(); _ = try await demandes()
        await y.passer(3); #expect(try await demandes() == 0, "en répit")
        await y.sy.passerSansRepit(); #expect(try await demandes() > 0, "demandée à la main")
    }

    /// L'espace est plein (A687) : ce qui tenait part, le reste attend ici en le disant, et repart dès qu'il y a la place.
    @Test func unEspacePleinSeDit() async throws {
        try await neuf()
        try await sql("update public.app_settings set quotas='{\"aids\":10,\"protocols\":10,\"sessions\":10,\"docs\":10}'")
        let p = try await Poste("leo@essai.fr"); await p.passer()
        for i in 0..<14 { var x = Aide.vierge(id: "q\(i)"); x.commun.titre = "Q\(i)"; p.b.enregistrer(x) }
        p.b.ajouterTache(ElementSuivi(ent: "q0", corps: "la tâche part quand même"))
        await p.passer(2)
        let n = try await sql("select id from cognitive_aids where owner=(select id from auth.users where email='leo@essai.fr') and deleted_at is null").count
        guard case .erreur(let e) = p.sy.etat else { Issue.record("rien n'est dit"); return }
        print("QUOTA", n, e)
        #expect(n == 10 && e.titre == "Quota atteint" && p.b.aides.filter { $0.id.hasPrefix("q") }.count == 14)
        #expect(try await sql("select 1 from aid_followups where body like '%quand même%'").count == 1, "le reste passe")
        p.b.supprimer(["q0", "q1", "q2", "q3", "q4", "q5"]); await p.passer(3); aJour(p, "place faite")
        // Un document que le serveur refuse : dit à chaque passage tant qu'il est cité, pas seulement au premier.
        for i in 6..<9 {
            var x = p.b.aide("q\(i)")!
            x.commun.documents = (0..<4).compactMap { n in if case .success(let d) = p.b.joindreDocument(Data("%PDF-1.4 \(i).\(n)".utf8), nom: "\(n).pdf", deja: n) { d } else { nil } }
            p.b.enregistrer(x)
        }
        await p.passer(); print("DOCS", p.sy.etat); await p.passer()
        guard case .erreur(let d) = p.sy.etat else { Issue.record("document refusé sans un mot"); return }
        #expect(d.titre == "Écriture refusée" && d.detail.contains("documents"))
        for i in 6..<9 { var x = p.b.aide("q\(i)")!; x.commun.documents = Array(x.commun.documents.prefix(3)); p.b.enregistrer(x) }
        try await sql("update public.app_settings set quotas='{\"docs\":500}'"); await p.sy.passerSansRepit(); aJour(p, "limite relevée")
    }

    /// Un compte neuf que l'administrateur n'a pas encore validé : rien ne part, rien ne se perd, puis tout part.
    @Test func unCompteAttendSaValidation() async throws {
        try await neuf(); try await sql("update public.app_settings set require_approval=true")
        let p = try await Poste("neuf@essai.fr"); await p.passer(2)
        #expect(p.sy.etat == .enAttente, "\(p.sy.etat)")
        var x = Aide.vierge(id: "att"); x.commun.titre = "En attente"; p.b.enregistrer(x); await p.passer()
        #expect(try await sql("select 1 from cognitive_aids where id='att'").isEmpty && p.b.aide("att") != nil)
        let chef = try await Poste("chef@essai.fr"), a = Administration(compte: chef.k); await a.charger()
        print("STATUT", await a.poserStatut(try #require(a.comptes?.first { $0.email == "neuf@essai.fr" }), "approved"))
        await p.passer(2); #expect(p.sy.etat == .ok); #expect(try await sql("select 1 from cognitive_aids where id='att'").count == 1)
        try await sql("update public.user_status set status='rejected' where email='neuf@essai.fr'")
        var y = p.b.aide("att")!; y.commun.titre = "Écrit après"; p.b.enregistrer(y); await p.passer()
        #expect(p.sy.etat == .refuse && p.b.aide("att")?.commun.titre == "Écrit après")
    }

    /// Le seul administrateur ne laisse pas une bibliothèque sans personne ; à deux, il part et garde une copie de rien.
    @Test func leDernierAdministrateur() async throws {
        try await neuf()
        let chef = try await Poste("chef@essai.fr"), ana = try await Poste("ana@essai.fr"); await chef.passer(); await ana.passer()
        let c = CreationBibliotheque(compte: chef.k); await c.charger(); _ = await c.creer("Seul", invites: ["ana@essai.fr"], role: "admin")
        await chef.passer(); let lib = try #require(chef.b.envoi.partagees.first)
        let g = GestionBibliotheque(compte: chef.k, id: lib.id, nom: lib.nom); await g.charger()
        print("QUITTER SEUL", await g.quitter()); await chef.passer(); #expect(chef.b.envoi.partagees.count == 1)
        await ana.passer(); _ = await ana.sy.repondre(try #require(ana.sy.invitations.first), accepter: true); await ana.passer()
        await g.charger(); print("QUITTER À DEUX", await g.quitter()); await chef.passer(2)
        #expect(chef.b.envoi.partagees.isEmpty && ana.b.envoi.partagees.first?.role == .administrateur)
        // Une aide en session quand la bibliothèque disparaît : la session tient, l'aide reste ouverte.
        var x = Aide.vierge(id: "enSoin"); x.commun.titre = "En soin"; x.commun.bibliotheque = lib.id; x.commun.statut = .validee; ana.b.enregistrer(x); await ana.passer()
        let leo = try await Poste("leo@essai.fr"); await leo.passer()
        let ga = GestionBibliotheque(compte: ana.k, id: lib.id, nom: lib.nom); await ga.charger(); print("INVITER", await ga.inviter("leo@essai.fr", role: "viewer"))
        await leo.passer(); _ = await leo.sy.repondre(try #require(leo.sy.invitations.first), accepter: true); await leo.passer()
        _ = leo.b.demarrer(leo.b.aide("enSoin")!); await ga.charger(); print("SUPPRIMER", await ga.supprimer()); await leo.passer(2); aJour(leo, "bibliothèque supprimée")
        #expect(leo.b.aide("enSoin") != nil && leo.b.session(pour: leo.b.aide("enSoin")!) != nil, "la session en cours tient")
        leo.b.terminer(leo.b.aide("enSoin")!); await leo.passer(2)
        print("APRÈS LA SESSION", leo.b.aide("enSoin")?.commun.bibliotheque as Any, leo.b.historique.count)
    }

    /// Créer une bibliothèque, inviter, répondre, changer un rôle, retirer : ce que chaque compte voit.
    @Test func laVieDUneBibliotheque() async throws {
        try await neuf()
        let chef = try await Poste("chef@essai.fr"), leo = try await Poste("leo@essai.fr"), ana = try await Poste("ana@essai.fr")
        await chef.passer(); await leo.passer(); await ana.passer()
        #expect(chef.sy.administrateur && !leo.sy.administrateur)
        let c = CreationBibliotheque(compte: chef.k); await c.charger()
        #expect(c.peutCreer == true)
        print("CREER", await c.creer("SMUR", invites: ["leo@essai.fr", "inconnu@essai.fr"], role: "editor"))
        await chef.passer(2); await leo.passer(2)
        let lib = try #require(chef.b.envoi.partagees.first)
        #expect(lib.nom == "SMUR" && lib.role == .administrateur)
        #expect(leo.sy.invitations.map(\.nom) == ["SMUR"] && leo.b.envoi.partagees.isEmpty)
        print("REPONDRE", await leo.sy.repondre(leo.sy.invitations[0], accepter: true))
        var x = Aide.vierge(id: "x1"); x.commun.titre = "Partagée"; x.commun.bibliotheque = lib.id; x.commun.statut = .validee; chef.b.enregistrer(x)
        var d = Aide.vierge(id: "x2"); d.commun.titre = "Brouillon"; d.commun.bibliotheque = lib.id; d.commun.statut = .brouillon; chef.b.enregistrer(d)
        chef.b.ajouterTache({ var t = ElementSuivi(ent: "x1", corps: "équipe"); t.lib = lib.id; return t }())
        await chef.passer(2); await leo.passer(3); aJour(leo, "leo"); try await refus("partagée", sauf: "invite_member")
        #expect(leo.b.aide("x1")?.commun.titre == "Partagée" && leo.b.aide("x2") != nil && leo.b.suivi.count == 1)
        let g = GestionBibliotheque(compte: chef.k, id: lib.id, nom: lib.nom); await g.charger()
        #expect(g.erreur == nil && g.acceptes.count == 2 && g.seulMembre == false)
        let m = try #require(g.acceptes.first { $0.email == "leo@essai.fr" })
        print("ROLE", await g.poserRole(m, "viewer")); await leo.passer(2)
        #expect(leo.b.aide("x2") == nil, "un lecteur ne garde pas le brouillon"); #expect(leo.b.aide("x1") != nil && !leo.b.peutModifier(lib.id))
        print("ROLE2", await g.poserRole(g.acceptes.first { $0.email == "leo@essai.fr" }!, "editor")); await leo.passer(2)
        #expect(leo.b.aide("x2") != nil, "le brouillon revient avec le rôle")
        print("RENOMMER", await g.renommer("SMUR 38") as Any); print("IA", await g.poserIA(false))
        print("INVITER", await g.inviter("ana@essai.fr", role: "viewer")); await ana.passer()
        #expect(ana.sy.invitations.count == 1); print("REFUSER", await ana.sy.repondre(ana.sy.invitations[0], accepter: false)); #expect(ana.sy.invitations.isEmpty)
        await leo.passer(); #expect(leo.b.envoi.partagees.first?.nom == "SMUR 38")
        // Écrit hors ligne par un membre retiré : jamais perdu, jamais dans la bibliothèque.
        var y = leo.b.aide("x1")!; y.commun.titre = "Écrit après coup"; y.commun.modifieLe = Date.now.timeIntervalSince1970 * 1000; leo.b.enregistrer(y)
        await g.charger(); print("RETIRER", await g.retirer(g.acceptes.first { $0.email == "leo@essai.fr" }!))
        await leo.passer(3); aJour(leo, "leo retiré")
        #expect(leo.b.envoi.partagees.isEmpty)
        print("RETIRE", leo.b.aides.map { ($0.commun.titre, $0.commun.bibliotheque ?? "perso") }, leo.sy.nonPubliees)
        await chef.passer(2); #expect(chef.b.aide("x1")?.commun.titre == "Partagée")
        print("QUITTER", await g.quitter()); print("SUPPRIMER", await g.supprimer())
        await chef.passer(3); #expect(chef.b.envoi.partagees.isEmpty)
        print("SUPPRIMEE", chef.b.aides.map { ($0.commun.titre, $0.commun.bibliotheque ?? "perso") })
        print("JOURNAL", (try await essai("journal").tableau ?? []).filter { ($0.tableau?.count ?? 0) > 4 }.map { String(decoding: $0.ecrire(), as: UTF8.self) })
    }

    @Test func lAdministration() async throws {
        try await neuf()
        try await sql("update app_settings set require_approval=true")
        let chef = try await Poste("chef@essai.fr"); await chef.passer()
        let n = try await Poste("nouveau@essai.fr"); await n.passer()
        #expect(n.sy.etat == .enAttente)
        let a = Administration(compte: chef.k); await a.charger()
        #expect(a.comptes?.count == 4 && a.aExaminer.map(\.email) == ["nouveau@essai.fr"] && a.etat != nil && a.quotas != nil && a.usage != nil && a.corbeille == 30 && a.orphelins != nil && a.modeCreation != nil)
        func c(_ e: String) -> CompteAdmin { a.comptes!.first { $0.email == e }! }
        print("ADM", await a.poserStatut(c("nouveau@essai.fr"), "approved")); await n.passer(2); aJour(n, "approuvé"); #expect(n.sy.etat != .enAttente)
        print("ADM", await a.poserCreateur(c("ana@essai.fr"), true)); #expect(c("ana@essai.fr").peutCreer)
        for m in ModeCreation.allCases { print("ADM", await a.poserModeCreation(m)); #expect(a.modeCreation == m) }
        for k in Quotas.Cle.allCases { print("ADM", await a.poserQuota(k, 77)); #expect(a.quotas?.valeurs[k] == 77) }
        print("ADM", await a.poserCorbeille(45)); #expect(a.corbeille == 45)
        print("ADM", await a.poserValidation(false)); #expect(!a.validationExigee)
        // La demande d'une bibliothèque, puis son accord.
        _ = await a.poserModeCreation(.admins)
        let leo = try await Poste("leo@essai.fr"); await leo.passer()
        let q = CreationBibliotheque(compte: leo.k); await q.charger(); #expect(q.peutCreer == false)
        print("DEMANDER", await q.creer("Régulation", invites: ["ana@essai.fr"], role: "viewer")); await q.charger(); #expect(q.demandes.count == 1)
        await a.charger(); print("DECIDER", await a.decider(try #require(a.demandes?.first), creer: true))
        await leo.passer(2); #expect(leo.b.envoi.partagees.map(\.nom) == ["Régulation"])
        await a.charger(); #expect(a.bibliotheques?.count == 1)
        _ = await a.poserValidation(true); print("ADM", await a.poserStatut(c("nouveau@essai.fr"), "rejected")); await n.passer(); #expect(n.sy.etat == .refuse)
        print("ADM", await a.supprimer(c("nouveau@essai.fr"))); #expect(a.comptes?.contains { $0.email == "nouveau@essai.fr" } == false)
        await n.passer(); print("SUPPRIMÉ VOIT", n.sy.etat, n.k.connecte)
        try await sql("insert into storage.objects(bucket_id,name,metadata,created_at) values('attachments','u/11111111-1111-1111-1111-111111111111/vieux.pdf','{\"size\":10}',now()-interval '9 days'),('attachments','u/11111111-1111-1111-1111-111111111111/neuf.pdf','{\"size\":10}',now())")
        await a.charger(); print("ORPHELINS", a.orphelins as Any); print("ADM", await a.supprimerOrphelins((a.orphelins ?? []).map(\.chemin))); #expect(a.orphelins?.count == 1)
        print("JOURNAL", (try await essai("journal").tableau ?? []).filter { ($0.tableau?.count ?? 0) > 4 }.map { String(decoding: $0.ecrire(), as: UTF8.self) })
    }

    /// Une session partagée de bout en bout : code, invité sans compte, gestes des deux côtés, main, départ, fin.
    @Test func leDirect() async throws {
        try await neuf()
        let h = try await Poste("ana@essai.fr"); await h.passer()
        let aide = try #require(h.b.aides.first { $0.commun.code == "ACR" })
        _ = h.b.demarrer(aide)
        let r = Relais(compte: h.k); try await r.heberger(session: h.b.session(pour: aide)!, aide: aide.json)
        let bi = Bibliotheque(dossier: FileManager.default.temporaryDirectory.appendingPathComponent("srv-" + UUID().uuidString))
        let i = Relais(compte: Compte(serveur: Self.s, transport: TransportSonde(), coffre: CoffreMemoire()))
        await #expect(throws: Relais.Refus.self) { try await i.rejoindre(code: "ZZZZ2222", role: "IDE") }
        try await i.rejoindre(code: try #require(r.code), role: "IDE")
        let copie = Migration.aide(try #require(i.fiche)); bi.enregistrer(copie); _ = bi.demarrer(copie)
        func tour(_ n: Int = 1) async { for _ in 0..<n { await r.tour(h.b); await i.tour(bi) } }
        await tour(2); #expect(r.participants.filter { !$0.hote }.count == 1)
        h.b.modifier(aide) { _ = $0.basculer(0, aide: aide, t: .now); if let c = aide.compteurs.first { $0.incrementer(c.id, aide: aide, t: .now) } }
        await tour(2); #expect(bi.session(pour: copie)?.coches == h.b.session(pour: aide)?.coches && bi.session(pour: copie)?.compteurs == h.b.session(pour: aide)?.compteurs)
        bi.modifier(copie) { $0.horodater("vu", t: .now); if let c = copie.compteurs.last { $0.incrementer(c.id, aide: copie, t: .now) } }
        await tour(3); #expect(h.b.session(pour: aide)?.compteurs == bi.session(pour: copie)?.compteurs)
        try await refus("direct", sauf: "share_join")
        let inv = r.participants.first { !$0.hote }!
        #expect(r.proposerMain(inv.id)); await tour(2); #expect(i.mainOfferte && i.prendreMain()); await tour(2)
        print("MAIN", r.role as Any, i.role as Any, r.participants.map { "\($0.libelle):\($0.role)" })
        try await refus("main", sauf: "share_join")
        try await r.admettre(); #expect(r.code != nil)
        await r.retirer(inv.id); await tour(2); print("RETIRÉ", i.statut, i.mode)
        await r.terminer(); print("FIN", r.statut, r.mode)
        print("JOURNAL", (try await essai("journal").tableau ?? []).filter { ($0.tableau?.count ?? 0) > 4 }.map { String(decoding: $0.ecrire(), as: UTF8.self) })
    }

    @Test func leCompteSeSupprime() async throws {
        try await neuf()
        let p = try await Poste("leo@essai.fr"); var x = Aide.vierge(id: "x"); x.commun.titre = "X"; p.b.enregistrer(x); await p.passer(2)
        #expect(try await sql("select 1 from cognitive_aids where id='x'").count == 1)
        try await p.k.supprimerLeCompte()
        #expect(!p.k.connecte && p.b.aide("x") != nil)
        #expect(try await sql("select 1 from auth.users where email='leo@essai.fr'").isEmpty)
        #expect(try await sql("select 1 from cognitive_aids where id='x'").isEmpty)
        try await refus("suppression")
    }

    /// Trois appareils, deux comptes, une bibliothèque : des gestes au hasard, un réseau qui coupe, perd une réponse, rend une
    /// erreur ou la page d'un portail. Au calme, tous disent la même chose, et rien de ce qui a été écrit n'est perdu.
    /// `GRAINE=n` : cette seule partie ; `PARTIES=n` : autant de parties.
    @Test(arguments: ProcessInfo.processInfo.environment["GRAINE"].flatMap(UInt64.init).map { $0...$0 } ?? 1...(ProcessInfo.processInfo.environment["PARTIES"].flatMap(UInt64.init) ?? 8))
    func auHasardToutConverge(_ graine: UInt64) async throws {
        var h = Hasard64(e: graine); func n(_ k: Int) -> Int { Int.random(in: 0..<k, using: &h) }
        try await neuf()
        let a1 = try await Poste("ana@essai.fr"), a2 = try await Poste("ana@essai.fr"), l = try await Poste("leo@essai.fr"), chef = try await Poste("chef@essai.fr")
        await chef.passer(); let cr = CreationBibliotheque(compte: chef.k); await cr.charger(); _ = await cr.creer("Garde", invites: ["ana@essai.fr", "leo@essai.fr"], role: "editor")
        for p in [a1, l] { await p.passer(); if let i = p.sy.invitations.first { _ = await p.sy.repondre(i, accepter: true) } }
        let P = [a1, a2, l]; for p in P { p.b.suivreHistorique(true); await p.passer(2) }
        let lib = try #require(a1.b.envoi.partagees.first?.id)
        var ecrits = 0, notes = Set<String>()
        func dernier() -> Double { Date.now.timeIntervalSince1970 * 1000 }
        for _ in 0..<60 {
            let p = P[n(3)], b = p.b
            let vives = b.aides.filter { $0.commun.supprimeLe == nil }, protos = b.protocoles.filter { $0.commun.supprimeLe == nil }
            switch n(14) {
            case 0: ecrits += 1; var x = Aide.vierge(id: "a\(ecrits)"); x.commun.titre = "A\(ecrits)"; x.commun.modifieLe = dernier(); if n(2) == 0 { x.commun.bibliotheque = lib }; x.commun.statut = .validee; b.enregistrer(x)
            case 1: ecrits += 1; var x = Protocole.vierge(id: "p\(ecrits)"); x.commun.titre = "P\(ecrits)"; if n(2) == 0 { x.commun.bibliotheque = lib }; x.commun.statut = .validee; b.enregistrer(x)
            case 2, 3: if var x = vives.randomElement(using: &h), b.ecrit(x.id) { ecrits += 1; x.commun.titre = "A\(ecrits)"; x.commun.modifieLe = dernier(); b.enregistrer(x) }
            case 4: if var x = protos.randomElement(using: &h) { ecrits += 1; x.texte = "T\(ecrits)"; b.enregistrer(x) }
            case 5: if let x = vives.randomElement(using: &h) { b.supprimer([x.id]) }
            case 6: if let x = b.corbeille.randomElement(using: &h) { _ = b.restaurer(x.id) }
            case 7: if let c = b.creerCategorie("C\(n(5))", bibliotheque: n(2) == 0 ? lib : nil), let x = vives.randomElement(using: &h) { b.ranger([x.id], dans: c.id) }
            case 8: if let x = vives.randomElement(using: &h) { _ = b.basculerEpingle(x.id) }
            case 9: if let x = vives.randomElement(using: &h) { ecrits += 1; var t = ElementSuivi(ent: x.id, corps: "S\(ecrits)"); t.lib = x.commun.bibliotheque; b.ajouterTache(t) }
            case 10: if let t = b.suivi.randomElement(using: &h) { if n(2) == 0 { b.basculerFait(t.id) } else { b.supprimerSuivi(t.id) } }
            case 11: if let x = vives.randomElement(using: &h) { ecrits += 1; b.ecrireNote(x.id, "N\(ecrits)"); notes.insert(x.id) }
            case 12: if let x = vives.randomElement(using: &h) { _ = b.demarrer(x); b.modifier(x) { $0.horodater("h", t: .now) }; b.terminer(x) }
            default: if let c = b.collections.randomElement(using: &h), let x = vives.randomElement(using: &h) { b.basculer([x.id], dans: c.id) } else { _ = b.creerCollection("K\(n(4))") }
            }
            if n(4) == 0 { try await essai("panne", ["motif": .string(["cognitive_aids", "protocols", "category_sets", "aid_followups", "user_state", "aid_notes", "sessions", "memberships", "rpc", "."][n(10)]), "mode": .string(["coupure", "500", "page", "perdue"][n(4)]), "fois": .number(Double(1 + n(2)))]) }
            if n(2) == 0 { await P[n(3)].passer() }
        }
        try await essai("panne", [:])
        for _ in 0..<5 { for p in P { await p.passer() } }
        for p in P { aJour(p, "graine \(graine)") }
        func dit(_ b: Bibliotheque, partage: Bool) -> [String: String] {
            var r: [String: String] = [:]
            // Un exemple livré et jamais touché reste sur son appareil quand le compte a déjà des aides (comme la PWA, `_initIfNeeded`).
            func e(_ c: Commun, _ t: String) { if Exemples.intact(c) { return }; if !partage || c.bibliotheque == lib { r[c.id] = "\(c.titre) \(t) \(c.supprimeLe != nil) \(c.bibliotheque ?? "perso") \(b.categorie(c.categorie)?.nom ?? (c.categorie.isEmpty ? "-" : "INCONNUE"))" } }
            for a in b.aides { e(a.commun, "") }; for p in b.protocoles { e(p.commun, p.texte) }
            for t in b.suivi where !partage || t.lib == lib { r["s" + t.id] = "\(t.corps) \(t.ouverte)" }
            for c in b.categories where !partage || c.bibliotheque == lib { r["c" + c.id] = c.nom }
            if !partage { for x in notes { r["n" + x] = b.notePerso(x) }; r["h"] = b.historique.map(\.id).sorted().joined(separator: " "); r["pins"] = b.epingles.sorted().joined(separator: " ")
                for c in b.collections { r["k" + c.id] = c.nom + c.ids.sorted().joined(separator: " ") } }
            return r
        }
        func egaux(_ x: [String: String], _ y: [String: String], _ q: String) {
            for k in Set(x.keys).union(y.keys).sorted() where x[k] != y[k] { Issue.record("graine \(graine) \(q) \(k) : \(x[k] ?? "ABSENT") ≠ \(y[k] ?? "ABSENT")") }
        }
        egaux(dit(a1.b, partage: false), dit(a2.b, partage: false), "même compte")
        egaux(dit(a1.b, partage: true), dit(l.b, partage: true), "bibliothèque")
        egaux(dit(a1.b, partage: false), dit(Bibliotheque(dossier: a1.b.dossier), partage: false), "relu")
    }

    /// Le jeton expire au milieu du travail (serveur lancé avec un jeton de 2 s) : rafraîchi, jamais déconnecté.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["JETON_COURT"] != nil)) func leJetonExpire() async throws {
        try await neuf()
        let p = try await Poste("ana@essai.fr")
        for i in 0..<6 {
            var x = Aide.vierge(id: "j\(i)"); x.commun.titre = "J\(i)"; p.b.enregistrer(x)
            async let u: Void = p.passer(); async let v = p.k.rpc("my_status"); _ = await u; _ = try await v
            try await Task.sleep(for: .milliseconds(700))
        }
        await p.passer(); aJour(p, "jeton"); #expect(p.k.connecte)
        #expect(try await sql("select 1 from cognitive_aids where id like 'j%'").count == 6)
    }
}

struct Hasard64: RandomNumberGenerator {
    var e: UInt64
    mutating func next() -> UInt64 { e &+= 0x9E37_79B9_7F4A_7C15; var z = e; z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9; z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB; return z ^ (z >> 31) }
}
