import Foundation
import Testing
import AidesModele
import AidesMoteur
import AidesBibliotheque
@testable import AidesCompte

/// TOUTES LES PANNES, REQUÊTE PAR REQUÊTE (troisième audit). Un passage de synchro complet est joué une fois pour compter
/// ses requêtes ; puis chacune échoue tour à tour, de neuf façons, une fois ou jusqu'à la fin du passage. Quand le réseau
/// revient, les deux appareils et le serveur disent la même chose, rien n'a disparu, et personne n'a été déconnecté.
enum Panne: String, CaseIterable {
    case jamaisPartie, reponsePerdue, erreur500, jetonRefuse, pageDeBlocage, pageEn200, tronquee, mauvaisType, vide, tropDeDemandes
}

fileprivate final class ReseauPanne: Transport, @unchecked Sendable {
    let vrai: FauxServeur
    var n = 0, cible = -1, tenue = false
    var panne = Panne.jamaisPartie
    var chemins: [String] = []
    /// Un geste joué pendant la requête `quand` : `avant` que le serveur ne la traite, ou après, avant sa réponse.
    var quand = -1, avant = false, geste: (@Sendable @MainActor () -> Void)?
    init(_ v: FauxServeur) { vrai = v }
    func envoyer(_ r: Requete, a s: Serveur) async throws -> Reponse {
        n += 1; chemins.append(r.methode + " " + r.chemin)
        if n == quand, let geste {
            if avant { await geste(); return try await vrai.envoyer(r, a: s) }
            let x = try await vrai.envoyer(r, a: s); await geste(); return x
        }
        guard cible > 0, tenue ? n >= cible : n == cible else { return try await vrai.envoyer(r, a: s) }
        let page = Data("<html><body>Accès au réseau : identifiez-vous</body></html>".utf8)
        switch panne {
        case .jamaisPartie: throw ErreurServeur(statut: nil, message: "coupé")
        case .reponsePerdue: _ = try await vrai.envoyer(r, a: s); throw ErreurServeur(statut: nil, message: "réponse perdue")
        case .erreur500: return Reponse(statut: 500, corps: Data("{\"message\":\"internal\"}".utf8))
        case .jetonRefuse: return Reponse(statut: 401, corps: Data("{\"message\":\"JWT expired\"}".utf8))
        case .pageDeBlocage: return Reponse(statut: 403, corps: page)
        case .pageEn200: return Reponse(statut: 200, corps: page)
        case .tronquee: let x = try await vrai.envoyer(r, a: s); return Reponse(statut: x.statut, corps: x.corps.prefix(x.corps.count / 2))
        case .mauvaisType: return Reponse(statut: 200, corps: Data("{\"id\":7,\"data\":[]}".utf8))
        case .vide: return Reponse(statut: 200, corps: Data())
        case .tropDeDemandes: return Reponse(statut: 429, corps: Data("{\"message\":\"rate\"}".utf8))
        }
    }
}

@Suite("Sondes · chaque requête en panne") @MainActor struct SondesReseau {
    static let png = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 1, 2, 3, 4])

    @MainActor fileprivate final class Poste {
        let b: Bibliotheque, s: Synchronisation, reseau: ReseauPanne, compte: Compte
        /// Le même téléphone, rouvert (`disque` : pour le tuer à la n-ième écriture).
        init(_ d: Poste, disque: any Disque = DisqueFichiers()) {
            b = Bibliotheque(dossier: d.b.dossier, disque: disque); reseau = d.reseau; compte = d.compte
            s = Synchronisation(compte: compte, bibliotheque: b)
        }
        init(_ srv: FauxServeur) async throws {
            b = Bibliotheque(dossier: dossierNeuf()); reseau = ReseauPanne(srv)
            compte = Compte(transport: reseau, coffre: CoffreMemoire())
            try await compte.verifierCode("v@exemple.fr", "12345678")
            s = Synchronisation(compte: compte, bibliotheque: b)
            let ex = b.aides.map(\.id); b.supprimer(ex); b.effacer(ex)
        }
        /// Un appareil qui a servi : de tout, écrit ici.
        func remplir(_ m: String) throws {
            var a = Aide.vierge(id: "aide" + m); a.commun.titre = "Aide " + m
            guard case .success(let doc) = b.joindreDocument(Data("%PDF-1.4 \(m)".utf8), nom: m + ".pdf", deja: 0) else { return }
            a.commun.documents = [doc]
            _ = a.ajouterImage("data:image/png;base64," + SondesReseau.png.base64EncodedString(), l: 4, h: 3, bloc: a.blocs[0].id)
            b.enregistrer(a)
            var j = Aide.vierge(id: "jetee" + m); j.commun.titre = "Jetée " + m; b.enregistrer(j); b.supprimer([j.id])
            var p = Protocole.vierge(id: "proto" + m); p.commun.titre = "Protocole " + m; p.texte = "Texte " + m; b.enregistrer(p)
            b.ajouterTache(ElementSuivi(ent: a.id, corps: "tâche " + m))
            b.ecrireNote(a.id, "note " + m)
            _ = b.basculerEpingle(a.id); _ = b.creerCollection("Collection " + m)
            var st = EtatAnnotations()
            var x = Annotation(id: "an" + m, t: "pen", p: 0, c: "rouge", at: 1_780_000_000_000); x.ps = [[10, 10, 20, 20]]
            st.a[x.id] = x; st.d[x.id] = 1_780_000_000_500
            b.enregistrerAnnotations(st, de: doc.id)
            b.suivreHistorique(true)
            _ = b.demarrer(a, t: Date(timeIntervalSinceNow: -600))
            b.modifier(a) { $0.horodater("repère " + m, t: Date(timeIntervalSinceNow: -500)) }
            b.terminer(a, t: Date(timeIntervalSinceNow: -400))
        }
        var etat: [String: String] {
            var r: [String: String] = [:]
            for a in b.aides {
                r["aide " + a.id] = (a.commun.supprimeLe != nil ? "corbeille " : "") + a.commun.titre + " · \(a.commun.images.count) image, \(a.commun.imagesEnAttente.count) attendue"
                if !b.notePerso(a.id).isEmpty { r["note " + a.id] = b.notePerso(a.id) }
                for d in a.commun.documents {
                    r["pdf " + a.id] = b.document(d.id).map { String(decoding: $0, as: UTF8.self) } ?? "absent"
                    r["annotations " + a.id] = b.annotations(de: d.id).a.keys.sorted().joined(separator: ",")
                }
            }
            for p in b.protocoles { r["protocole " + p.id] = p.commun.titre + "|" + p.texte }
            for t in b.suivi { r["tâche " + t.corps] = "là" }
            r["accès direct"] = b.epingles.filter { b.element($0) != nil }.sorted().joined(separator: ",")
            for c in b.collections { r["collection " + c.nom] = "là" }
            for h in b.historique { r["session " + h.id] = "là" }
            return r
        }
    }

    /// Rend l'état final des deux postes ; `passe` : quel passage du poste A subit la panne (0 : aucun, sert à compter).
    fileprivate func jouer(_ panne: Panne?, _ cible: Int, tenue: Bool, passe: Int) async throws -> (Poste, Poste, FauxServeur, Int, String) {
        let srv = FauxServeur()
        srv.sous { srv.membres = ["L1"] }
        let z = try await Poste(srv); try z.remplir("Z"); await z.s.passer(); await z.s.passer()
        let a = try await Poste(srv); try a.remplir("A")
        if passe == 2 {
            await a.s.passer(); await z.s.passer()
            // De quoi faire au second passage : chacun a modifié de son côté.
            try await Task.sleep(for: .milliseconds(2))
            for (d, autre) in [(a, "aideZ"), (z, "aideA")] {
                if var x = d.b.aide(autre) { x.commun.titre += " bis"; x.commun.modifieLe += 5000; d.b.enregistrer(x) }
                d.b.ecrireNote("jetee", "x"); d.b.ajouterTache(ElementSuivi(ent: autre, corps: "bis de l'autre " + autre))
            }
            await z.s.passer()
        }
        a.reseau.n = 0; a.reseau.chemins = []; a.reseau.cible = cible; a.reseau.tenue = tenue
        if let panne { a.reseau.panne = panne }
        await a.s.passer()
        let total = a.reseau.n, ou = cible > 0 && cible <= a.reseau.chemins.count ? a.reseau.chemins[cible - 1] : ""
        a.reseau.cible = -1
        for _ in 0..<3 { await a.s.passer(); await z.s.passer() }
        return (a, z, srv, total, ou)
    }

    /// Écrit sans compte sur ce téléphone, puis connexion à un compte qui a déjà des aides : tout arrive sur l'autre appareil.
    @Test func ceQuiEstEcritAvantLaConnexionPart() async throws {
        let srv = FauxServeur()
        let z = try await Poste(srv); try z.remplir("Z"); await z.s.passer()
        let b = Bibliotheque(dossier: dossierNeuf()); let exemples = Set(b.aides.map(\.id))
        var x = Aide.vierge(id: "mienne"); x.commun.titre = "Écrite dans l'avion"; b.enregistrer(x)
        var p = Protocole.vierge(id: "monproto"); p.commun.titre = "Aussi"; b.enregistrer(p)
        let k = Compte(transport: srv, coffre: CoffreMemoire()); try await k.verifierCode("v@exemple.fr", "12345678")
        let s = Synchronisation(compte: k, bibliotheque: b)
        await s.passer(); await z.s.passer()
        #expect(z.b.aide("mienne") != nil && z.b.protocole("monproto") != nil)
        #expect(!z.b.aides.contains { exemples.contains($0.id) }, "les exemples intacts ne partent pas")
        // Un appareil resté dans l'état d'avant la correction (notée « envoyée », jamais partie) se répare au passage suivant.
        srv.sous { srv.tables["cognitive_aids"]!["mienne"] = nil }
        #expect(b.envoi.persoRevu.count == 2)
        var j = b.envoi.json.objet!; j["persoRevu"] = nil
        try JSON.object(j).ecrire().write(to: b.dossier.appendingPathComponent("synchro.json"))
        let b2 = Bibliotheque(dossier: b.dossier); let s2 = Synchronisation(compte: k, bibliotheque: b2)
        await s2.passer(); await s2.passer()
        #expect(srv.sous { srv.tables["cognitive_aids"]!["mienne"] } != nil)
    }

    private func normal(_ e: [String: String]) -> [String: String] { e.filter { !$0.key.hasPrefix("session") } }

    @Test(arguments: [1, 2]) func chaqueRequeteEchoueDeToutesLesFacons(_ passe: Int) async throws {
        let (a0, z0, _, total, _) = try await jouer(nil, -1, tenue: false, passe: passe)
        let sain = normal(a0.etat)
        #expect(sain == normal(z0.etat), "sans panne, les deux appareils se rejoignent")
        #expect(a0.etat.filter { $0.key.hasPrefix("session") }.count == 2, "\(a0.etat.keys.sorted())")
        var ko: [String: [String]] = [:], joues = 0, tirage = 0
        let tout = ProcessInfo.processInfo.environment["SONDES"] != nil   // sinon une partie sur onze (20 s)
        // Une réponse coupée en deux est refusée par URLSession (longueur annoncée) ; un 200 vide à une écriture ne se
        // distingue pas d'une réussite. Ces deux-là ne se jugent que sur les lectures.
        for tenue in [false, true] { for panne in Panne.allCases { for i in 1...total {
            tirage += 1; if !tout, tirage % 11 != 0 { continue }
            joues += 1
            let (a, z, _, _, ou) = try await jouer(panne, i, tenue: tenue, passe: passe)
            var e: [String] = []
            if a.compte.session == nil { e.append("DÉCONNECTÉ") }
            for (nom, d) in [("A", a), ("Z", z)] {
                let x = normal(d.etat)
                for k in Set(x.keys).union(sain.keys).sorted() where x[k] != sain[k] { e.append("\(nom) \(k) : \(x[k] ?? "absent") au lieu de \(sain[k] ?? "absent")") }
                if d.etat.filter({ $0.key.hasPrefix("session") }).count != 2 { e.append("\(nom) sessions") }
            }
            if !a.b.aEnvoyer.isEmpty { e.append("reste à envoyer") }
            if case .ok = a.s.etat {} else { e.append("état final \(a.s.etat)") }
            if panne == .vide || panne == .mauvaisType, ou.hasPrefix("POST") || tenue { continue }
            if panne == .tronquee { continue }
            for l in e { ko[l, default: []].append("\(panne.rawValue)\(tenue ? "+" : "") @\(i) \(ou.prefix(70))") }
        } } }
        print("SONDE RESEAU passe \(passe) : \(total) requêtes, \(joues) parties")
        for (k, v) in ko.sorted(by: { $0.value.count > $1.value.count }).prefix(25) { print("KO \(v.count)× \(k)\n     \(v.prefix(4).joined(separator: "\n     "))") }
        #expect(ko.isEmpty, "\(ko.count) écarts sur \(joues) parties")
    }

    /// ÉCRIT HORS LIGNE, ENVOYÉ PLUS TARD : ce qu'un appareil écrit à 10 h sans réseau et envoie à 11 h porte l'heure de
    /// 10 h. L'autre, déjà synchronisé à 10 h 30, le reçoit quand même.
    @Test func ceQuiEstEcritHorsLigneArriveMalgreLeRetard() async throws {
        let srv = FauxServeur()
        let z = try await Poste(srv); try z.remplir("Z"); await z.s.passer()
        let a = try await Poste(srv); try a.remplir("A")
        for _ in 0..<2 { await a.s.passer(); await z.s.passer() }
        let h = Date.now.timeIntervalSince1970 * 1000 - 3_600_000, att = a.b.aide("aideA")!.commun.documents[0].id
        // Hors ligne, il y a une heure.
        a.b.ajouterTache(ElementSuivi(ent: "aideA", corps: "hors ligne", maintenant: Date(timeIntervalSince1970: h / 1000)))
        var st = a.b.annotations(de: att)
        var x = Annotation(id: "anH", t: "pen", p: 0, c: "rouge", at: h); x.ps = [[5, 5, 9, 9]]; st.a[x.id] = x; st.d[x.id] = h
        a.b.enregistrerAnnotations(st, de: att)
        var n = Aide.vierge(id: "horsligne"); n.commun.titre = "Hors ligne"; n.commun.modifieLe = h; a.b.enregistrer(n)
        var m = a.b.aide("aideZ")!; m.commun.titre = "Z hors ligne"; m.commun.modifieLe = max(h, m.commun.modifieLe + 1); a.b.enregistrer(m)
        a.b.supprimer(["protoA"]); a.b.effacer(["jeteeA"]); a.b.ecrireNote("aideZ", "note hors ligne")
        if let t = a.b.suivi.first(where: { $0.corps == "tâche Z" }) { a.b.supprimerSuivi(t.id) }
        // Pendant ce temps, l'autre continue et se synchronise.
        z.b.ajouterTache(ElementSuivi(ent: "aideZ", corps: "en ligne"))
        let az = z.b.aide("aideZ")!.commun.documents[0].id
        var sz = z.b.annotations(de: az); let t = Date.now.timeIntervalSince1970 * 1000
        var y = Annotation(id: "anL", t: "pen", p: 0, c: "rouge", at: t); y.ps = [[5, 5, 9, 9]]; sz.a[y.id] = y; sz.d[y.id] = t
        z.b.enregistrerAnnotations(sz, de: az)
        await z.s.passer(); await z.s.passer()
        await a.s.passer(); await z.s.passer(); await z.s.passer()
        #expect(z.b.aide("horsligne") != nil, "aide")
        #expect(z.b.aide("aideZ")?.commun.titre == "Z hors ligne", "aide modifiée")
        #expect(z.b.protocole("protoA")?.commun.supprimeLe != nil && z.b.aide("jeteeA") == nil, "suppressions")
        #expect(z.b.notePerso("aideZ") == "note hors ligne", "note")
        #expect(!z.b.suivi.contains { $0.corps == "tâche Z" }, "tâche supprimée")
        #expect(z.b.suivi.contains { $0.corps == "hors ligne" }, "tâche")
        #expect(z.b.annotations(de: att).a["anH"] != nil, "annotation")
    }

    /// La même ligne écrite en retard par un appareil qui la date encore de son écriture (l'app web) : la relecture entière
    /// d'une fois par jour la trouve.
    @Test func laRelectureDUnJourTrouveCeQuiEstArriveEnRetard() async throws {
        let srv = FauxServeur()
        let a = try await Poste(srv); try a.remplir("A"); await a.s.passer(); await a.s.passer()
        let h = Horodatage.iso(Date.now.timeIntervalSince1970 * 1000 - 3_600_000)
        srv.sous { srv.tables["aid_followups"]!["tard"] = ["id": "tard", "library_id": .null, "entity_id": "aideA", "kind": "note", "body": "en retard",
            "task": .null, "author": "", "deleted": false, "updated_at": .string(h)] }
        await a.s.passer(); await a.s.passer()
        #expect(!a.b.suivi.contains { $0.corps == "en retard" }, "derrière le curseur")
        // Un jour plus tard, l'app rouverte.
        let f = a.b.dossier.appendingPathComponent("synchro.json")
        var j = JSON.lire(try Data(contentsOf: f))!.objet!; j["releveLe"] = .number(j["releveLe"]!.nombre! - 90_000_000)
        try JSON.object(j).ecrire().write(to: f)
        let demain = Poste(a); await demain.s.passer()
        #expect(demain.b.suivi.contains { $0.corps == "en retard" })
    }

    /// OUVRIR UNE AIDE NE RANGE RIEN. Le téléphone ouvre une aide (l'usage change) après que la tablette a créé une collection :
    /// son rangement, inchangé, ne doit pas passer pour plus récent et défaire celui de la tablette. L'empreinte suivait
    /// l'ordre d'un dictionnaire, tiré au hasard : elle changeait sans que rien n'ait changé.
    @Test func ouvrirUneAideNeDefaitPasLeRangementDeLAutre() async throws {
        var perdues = 0
        for _ in 0..<12 {
            let srv = FauxServeur()
            let tab = try await Poste(srv); try tab.remplir("T"); await tab.s.passer(); await tab.s.passer()
            var tel = try await Poste(srv); await tel.s.passer(); await tel.s.passer()
            _ = tel.b.creerCollection("Du téléphone"); await tel.s.passer(); await tab.s.passer()
            _ = tab.b.creerCollection("De la tablette"); await tab.s.passer()
            try await Task.sleep(for: .milliseconds(3))   // horloge : le téléphone est ouvert après
            tel = Poste(tel)
            tel.b.ouvert("aideT")
            await tel.s.passer(); await tab.s.passer()
            if !tel.b.collections.contains(where: { $0.nom == "De la tablette" }) || !tab.b.collections.contains(where: { $0.nom == "De la tablette" }) { perdues += 1 }
        }
        #expect(perdues == 0, "\(perdues) collections perdues sur 12")
    }

    /// UN GESTE PENDANT CHAQUE ATTENTE DU RÉSEAU : l'utilisateur continue pendant que l'app se synchronise. Ce qu'il fait
    /// n'est ni perdu, ni défait par la réponse qui arrive, et rejoint l'autre appareil.
    @Test func unGestePendantChaqueRequete() async throws {
        let gestes: [(String, @MainActor (Bibliotheque) -> Void, @MainActor (Bibliotheque) -> Bool)] = [
            ("modifier une aide", { b in var a = b.aide("aideA")!; a.commun.titre = "Changée"; a.commun.modifieLe = Date.now.timeIntervalSince1970 * 1000; b.enregistrer(a) }, { $0.aide("aideA")?.commun.titre == "Changée" }),
            ("modifier l'aide de l'autre", { b in guard var a = b.aide("aideZ") else { return }; a.commun.titre = "Changée"; a.commun.modifieLe = Date.now.timeIntervalSince1970 * 1000 + 6000; b.enregistrer(a) }, { $0.aide("aideZ")?.commun.titre == "Changée" }),
            ("modifier un protocole", { b in var p = b.protocole("protoA")!; p.texte = "Changé"; p.commun.modifieLe = Date.now.timeIntervalSince1970 * 1000; b.enregistrer(p) }, { $0.protocole("protoA")?.texte == "Changé" }),
            ("créer", { b in var a = Aide.vierge(id: "neuve"); a.commun.titre = "Neuve"; b.enregistrer(a) }, { $0.aide("neuve") != nil }),
            ("supprimer", { $0.supprimer(["aideA"]) }, { $0.aide("aideA")?.commun.supprimeLe != nil }),
            ("effacer", { $0.effacer(["jeteeA"]) }, { $0.aide("jeteeA") == nil }),
            ("restaurer", { _ = $0.restaurer("jeteeA") }, { $0.aide("jeteeA").map { $0.commun.supprimeLe == nil } ?? false }),
            ("écrire une note", { $0.ecrireNote("aideA", "note changée") }, { $0.notePerso("aideA") == "note changée" }),
            ("effacer une note", { $0.ecrireNote("aideA", "") }, { $0.notePerso("aideA") == "" }),
            ("ajouter une tâche", { $0.ajouterTache(ElementSuivi(ent: "aideA", corps: "neuve")) }, { $0.suivi.contains { $0.corps == "neuve" } }),
            ("modifier une tâche", { b in guard var t = b.suivi.first(where: { $0.corps == "tâche A" }) else { return }; t.corps = "tâche changée"; b.modifierTache(t) }, { b in b.suivi.contains { $0.corps == "tâche changée" } && !b.suivi.contains { $0.corps == "tâche A" } }),
            ("supprimer une tâche", { b in if let t = b.suivi.first(where: { $0.corps == "tâche A" }) { b.supprimerSuivi(t.id) } }, { b in !b.suivi.contains { $0.corps == "tâche A" } }),
            ("épingler", { b in if !b.estEpingle("jetee") { _ = b.basculerEpingle("protoA") } }, { $0.estEpingle("protoA") }),
            ("créer une collection", { _ = $0.creerCollection("Neuve") }, { $0.collections.contains { $0.nom == "Neuve" } }),
            ("supprimer une collection", { b in if let c = b.collections.first(where: { $0.nom == "Collection A" }) { b.supprimerCollection(c.id) } }, { b in !b.collections.contains { $0.nom == "Collection A" } }),
            ("créer une catégorie", { _ = $0.creerCategorie("Neuve") }, { $0.categories.contains { $0.nom == "Neuve" } }),
            ("annoter", { b in guard let d = b.aide("aideA")?.commun.documents.first else { return }; var st = b.annotations(de: d.id)
                var x = Annotation(id: "anN", t: "pen", p: 0, c: "rouge", at: Date.now.timeIntervalSince1970 * 1000); x.ps = [[5, 5, 9, 9]]; st.a[x.id] = x; st.d[x.id] = x.at; b.enregistrerAnnotations(st, de: d.id) },
             { b in (b.aide("aideA")?.commun.documents.first).map { b.annotations(de: $0.id).a["anN"] != nil } ?? false }),
            ("supprimer une session", { b in if let h = b.historique.first(where: { $0.aideId == "aideA" }) { b.supprimerDeLHistorique(h.id) } }, { b in !b.historique.contains { $0.aideId == "aideA" } }),
            ("terminer une session", { b in let p = b.aide("aideA")!; _ = b.demarrer(p); b.terminer(p) }, { b in b.historique.filter { $0.aideId == "aideA" }.count == 2 }),
        ]
        func jouer(_ g: Int?, _ i: Int, avant: Bool, passe: Int) async throws -> (Poste, Poste, Int, String) {
            let srv = FauxServeur()
            let z = try await Poste(srv); try z.remplir("Z"); await z.s.passer(); await z.s.passer()
            let a = try await Poste(srv); try a.remplir("A"); z.b.suivreHistorique(true)
            if passe == 2 {
                await a.s.passer(); await z.s.passer()
                try await Task.sleep(for: .milliseconds(2))
                if var x = z.b.aide("aideZ") { x.commun.titre += " bis"; x.commun.modifieLe += 5000; z.b.enregistrer(x) }
                a.b.ecrireNote("autre", "x"); await z.s.passer()
            }
            a.reseau.n = 0; a.reseau.chemins = []; a.reseau.quand = i; a.reseau.avant = avant
            let b = a.b
            if let g { let f = gestes[g].1; a.reseau.geste = { f(b) } }
            await a.s.passer()
            let n = a.reseau.n, ou = i > 0 && i <= n ? a.reseau.chemins[i - 1] : ""
            a.reseau.geste = nil
            for _ in 0..<3 { await a.s.passer(); await z.s.passer() }
            return (a, z, n, ou)
        }
        var ko: [String: [String]] = [:], joues = 0, tirage = 0
        let tout = ProcessInfo.processInfo.environment["SONDES"] != nil
        for passe in [1, 2] {
            let total = try await jouer(nil, -1, avant: false, passe: passe).2
            for (g, (nom, _, ok)) in gestes.enumerated() { for avant in [true, false] { for i in 1...total {
                tirage += 1; if !tout, tirage % 13 != 0 { continue }
                joues += 1
                let (a, z, _, ou) = try await jouer(g, i, avant: avant, passe: passe)
                func dire(_ m: String) { ko["\(nom) · \(m)", default: []].append("p\(passe) \(avant ? "avant" : "après") @\(i) \(ou.prefix(80))") }
                // Pas encore reçue à cet instant : le geste n'a pas pu se faire.
                if nom == "modifier l'aide de l'autre", a.b.aide("aideZ")?.commun.titre.hasPrefix("Aide Z") == true, passe == 1 { continue }
                if !ok(a.b) { dire("perdu ICI") }
                if !ok(z.b) { dire("absent de l'autre") }
                if a.b.aEnvoyer.count + a.b.suiviAEnvoyer.count > 0 { dire("reste à envoyer") }
            } } }
            print("SONDE GESTES passe \(passe) : \(total) requêtes")
        }
        print("SONDE GESTES \(joues) parties")
        for (k, v) in ko.sorted(by: { $0.key < $1.key }) { print("KO \(v.count)× \(k)\n     \(v.prefix(5).joined(separator: "\n     "))") }
        #expect(ko.isEmpty, "\(ko.count) écarts sur \(joues) parties")
    }

    /// L'app tuée à la n-ième écriture d'un passage (tout ce qui suit n'atteint plus le disque), puis rouverte : les deux
    /// appareils se rejoignent, rien ne disparaît, rien ne se dédouble. `lecteur` : le poste ne fait que lire la bibliothèque.
    @Test(arguments: [(1, false), (2, false), (2, true)]) func appTueeAChaqueEcriture(_ passe: Int, _ lecteur: Bool) async throws {
        func jouer(_ n: Int) async throws -> ([String: String], [String: String], Poste, [String]) {
            let srv = FauxServeur(); srv.sous { srv.membres = ["L1"] }
            let z = try await Poste(srv); try z.remplir("Z"); await z.s.passer(); await z.s.passer()
            func equipe(_ i: Int, _ t: String, _ a: Double) {
                var e = Aide.vierge(id: "eq\(i)"); e.commun.titre = t; e.commun.bibliotheque = "L1"; e.commun.modifieLe = a
                srv.sous { srv.tables["cognitive_aids"]![e.id] = ["id": .string(e.id), "library_id": "L1", "owner": "u2", "data": e.json,
                    "updated_at": .string(Horodatage.iso(a)), "deleted_at": .null] }
                let x = ElementSuivi(ent: e.id, corps: "à revoir " + t)
                srv.sous { srv.tables["aid_followups"]!["eqt\(i)"] = ["id": .string("eqt\(i)"), "library_id": "L1", "entity_id": .string(e.id), "kind": .string(x.k.rawValue),
                    "body": .string(x.corps), "task": .null, "author": "u2", "deleted": false, "updated_at": .string(Horodatage.iso(a))] }
            }
            let t0 = Date.now.timeIntervalSince1970 * 1000 - 100_000
            for i in 0..<3 { equipe(i, "Équipe \(i)", t0) }
            var a = try await Poste(srv); try a.remplir("A")
            if lecteur { srv.sous { srv.role = "viewer" } }
            if passe == 2 { await a.s.passer(); await z.s.passer(); for i in 0..<3 { equipe(i, "Équipe \(i) v2", t0 + 50_000) } }
            let mort = DisqueCompte(n)
            a = Poste(a, disque: mort); mort.part()
            await a.s.passer()
            let noms = mort.noms
            a = Poste(a)
            for _ in 0..<2 { await a.s.passer(); await z.s.passer() }
            for i in 0..<3 { equipe(i, "Équipe \(i) fin", t0 + 90_000) }
            for _ in 0..<2 { await a.s.passer(); await z.s.passer() }
            return (a.etat, z.etat, a, noms)
        }
        func compte(_ d: Poste) -> [String: String] {
            var r = normal(d.etat)
            for x in d.b.aides { r["titres " + x.commun.titre] = "\(d.b.aides.filter { $0.commun.titre == x.commun.titre }.count)" }
            r["à envoyer"] = "\(d.b.aEnvoyer.count) \(d.b.suiviAEnvoyer.count)"; r["sessions"] = "\(d.b.historique.count)"
            r["perso"] = "\(d.b.aides.filter { $0.commun.bibliotheque == nil }.count)"
            // Une version gardée en double après une coupure ne perd rien : non jugée.
            return r
        }
        let (_, _, a0, noms) = try await jouer(100_000)
        let sain = compte(a0)
        #expect(sain["titres Équipe 0 fin"] == "1" && sain["tâche à revoir Équipe 0 fin"] == "là", "\(sain)")
        var ko: [String: [Int]] = [:]
        for k in 0...noms.count {
            let (_, _, a, _) = try await jouer(k)
            let x = compte(a)
            for c in Set(x.keys).union(sain.keys) where x[c] != sain[c] { ko["\(c) : \(x[c] ?? "absent") au lieu de \(sain[c] ?? "absent")", default: []].append(k) }
            if a.b.sessions.count != 0 { ko["session vive", default: []].append(k) }
        }
        print("SONDE DISQUE SYNCHRO passe \(passe) lecteur \(lecteur) : \(noms.count) écritures : \(noms.joined(separator: " "))")
        for (l, k) in ko.sorted(by: { $0.key < $1.key }) { print("KO \(l) @\(k)") }
        #expect(ko.isEmpty, "\(ko.count) écarts")
    }
}

/// Un disque qui n'écrit plus rien passé la n-ième écriture (l'app a été tuée), compté depuis `part`.
final class DisqueCompte: Disque, @unchecked Sendable {
    private let n: Int, vrai = DisqueFichiers(), verrou = NSLock()
    private var actif = false
    private(set) var noms: [String] = []
    init(_ n: Int) { self.n = n }
    func part() { actif = true }
    var disponible: Bool { true }
    func existe(_ u: URL) -> Bool { vrai.existe(u) }
    func lire(_ u: URL) throws -> Data { try vrai.lire(u) }
    func ecrire(_ d: Data, _ u: URL) throws {
        let ok = verrou.withLock { () -> Bool in guard actif else { return true }; noms.append(u.lastPathComponent); return noms.count <= n }
        if ok { try vrai.ecrire(d, u) }
    }
    func proteger(_ dossier: URL) {}
}

// A2130 (A1571 de la PWA) : le document personnel (catégories, épingles, collections) ne s'écrase plus en entier.
extension SondesReseau {
    private func deux() async throws -> (FauxServeur, Poste, Poste) {
        let srv = FauxServeur()
        let a = try await Poste(srv); try a.remplir("A"); await a.s.passer(); await a.s.passer()
        let b = try await Poste(srv); await b.s.passer(); await b.s.passer()
        return (srv, a, b)
    }
    private func fin(_ a: Poste, _ b: Poste) async { for _ in 0..<3 { await a.s.passer(); await b.s.passer() } }

    /// Un appareil NEUF se connecte : rien du compte ne bouge.
    @Test func appareilNeuf() async throws {
        let (srv, a, _) = try await deux()
        let c = a.b.categories.map(\.id), k = a.b.collections.map(\.nom), e = a.b.epingles
        let n = try await Poste(srv); _ = n.b.creerCollection("Avant de me connecter"); await n.s.passer(); await n.s.passer(); await a.s.passer()
        for p in [a, n] {
            #expect(Set(c).isSubset(of: p.b.categories.map(\.id)) && Set(k).isSubset(of: p.b.collections.map(\.nom)) && Set(e).isSubset(of: p.b.epingles))
        }
    }

    /// L'un range hors ligne, l'autre range et se synchronise ; quel que soit l'ordre des gestes, les deux se gardent.
    @Test(arguments: [true, false]) func horsLigne(_ iciDabord: Bool) async throws {
        let (_, a, b) = try await deux()
        func ici() { _ = a.b.creerCollection("D'ici") }
        func la() async { _ = b.b.creerCategorie("De là-bas"); _ = b.b.creerCollection("De là-bas"); await b.s.passer() }
        if iciDabord { ici(); try await Task.sleep(for: .milliseconds(4)); await la() } else { await la(); try await Task.sleep(for: .milliseconds(4)); ici() }
        await fin(a, b)
        for (n, p) in [("ici", a), ("là-bas", b)] {
            #expect(p.b.collections.contains { $0.nom == "D'ici" }, "\(n) : la collection d'ici")
            #expect(p.b.collections.contains { $0.nom == "De là-bas" }, "\(n) : la collection de là-bas")
            #expect(p.b.categories.contains { $0.nom == "De là-bas" }, "\(n) : la catégorie de là-bas")
        }
    }

    /// Ce qu'un appareil retire ne revient pas parce que l'autre a rangé autre chose.
    @Test func ceQuiEstRetireNeRevientPas() async throws {
        let (_, a, b) = try await deux()
        let c = a.b.collections.first { $0.nom == "Collection A" }!
        a.b.supprimerCollection(c.id)
        try await Task.sleep(for: .milliseconds(4))
        _ = b.b.creerCollection("De là-bas"); await b.s.passer()
        await fin(a, b)
        for p in [a, b] {
            #expect(!p.b.collections.contains { $0.nom == "Collection A" }); #expect(p.b.collections.contains { $0.nom == "De là-bas" })
        }
    }

    /// La même collection, des deux côtés : ce que chacun y a mis ou retiré. Et une préférence réglée ici ne défait rien.
    @Test func laMemeCollectionDesDeuxCotes() async throws {
        let (_, a, b) = try await deux()
        let k = a.b.creerCollection("Garde")!.id; await fin(a, b)
        a.b.basculer(["aideA"], dans: k); a.b.poserPreference("theme", "dark")
        try await Task.sleep(for: .milliseconds(4))
        b.b.basculer(["protoA"], dans: k); _ = b.b.creerCategorie("De là-bas"); await b.s.passer()
        await fin(a, b)
        for p in [a, b] {
            #expect(Set(p.b.collections.first { $0.id == k }?.ids ?? []) == ["aideA", "protoA"])
            #expect(p.b.categories.contains { $0.nom == "De là-bas" }); #expect(p.b.theme == "dark")
        }
    }

    /// A2131 : les exemples d'un appareil n'existent que sur lui. Épinglés, ils ne partent pas, et restent à lui.
    @Test func lAccesDirectNEnvoiePasLesExemplesDIci() async throws {
        let srv = FauxServeur()
        var x = Aide.vierge(); x.commun.titre = "Du compte"
        srv.sous { srv.tables["cognitive_aids"]![x.id] = Synchro.ligne(.aide(x), proprietaire: "u1") }
        // `Poste` efface les exemples du premier lancement (leurs épingles avec, ici) ; on en pose de neufs.
        func neuf() async throws -> Poste {
            let p = try await Poste(srv)
            for e in p.b.epingles { _ = p.b.basculerEpingle(e) }
            p.b.ajouterExemples()
            for e in p.b.epingles { _ = p.b.demarrer(p.b.aide(e)!) }   // ils servent : ils restent sur l'appareil (A2143)
            return p
        }
        let a = try await neuf(), b = try await neuf()
        let ea = a.b.epingles, eb = b.b.epingles
        #expect(ea.count == 2 && eb.count == 2 && Set(ea).isDisjoint(with: eb))
        await fin(a, b)
        #expect(a.b.epingles == ea); #expect(b.b.epingles == eb)
        #expect(srv.sous { srv.tables["category_sets"]!.values.first { $0["scope_key"].chaine?.hasPrefix("personal") == true }?["data"]["pins"].tableau } == [])
        #expect(a.b.basculerEpingle(x.id) == nil); await fin(a, b)
        #expect(Set(a.b.epingles) == Set(ea + [x.id])); #expect(Set(b.b.epingles) == Set(eb + [x.id]))
        // Un appareil neuf dans ce compte déjà rangé : l'Accès direct du compte, rien d'autre.
        let c = try await neuf(); await c.s.passer(); await c.s.passer()
        #expect(c.b.epingles == [x.id]); await fin(a, c)
        #expect(a.b.epingles.contains(x.id)); #expect(c.b.epingles == [x.id])
    }

    /// Au repos, rien ne part.
    @Test func auReposRienNePart() async throws {
        let (srv, a, b) = try await deux()
        let t = srv.sous { srv.tables["category_sets"] }
        await fin(a, b)
        #expect(srv.sous { srv.tables["category_sets"] } == t)
    }
}

/// A2149 : quarante éléments changés ailleurs arrivent d'un coup. Les versions remplacées s'écrivent UNE fois, et d'abord.
@Suite("Synchro · un lot remplacé") @MainActor struct LotRemplace {
    private func jouer(_ table: String, coupe: Int) -> (DisqueCompte, Bibliotheque) {
        let d = FileManager.default.temporaryDirectory.appendingPathComponent("lot-\(UUID().uuidString)")
        let disque = DisqueCompte(coupe), b = Bibliotheque(dossier: d, disque: disque)
        var lignes: [JSON] = []
        for i in 0..<40 {
            var j: JSON
            if table == "protocols" {
                var p = Protocole.vierge(); p.commun.titre = "Avant \(i)"; b.enregistrer(p); j = b.protocole(p.id)!.json
            } else {
                var a = Aide.vierge(); a.commun.titre = "Avant \(i)"; b.enregistrer(a); j = b.aide(a.id)!.json
            }
            var o = j.objet!; o["title"] = .string("Après \(i)"); o["updatedAt"] = .number(o["updatedAt"]!.nombre! + 60_000); j = .object(o)
            lignes.append(.object(["id": o["id"]!, "data": j, "updated_at": o["updatedAt"]!]))
        }
        disque.part()
        _ = b.appliquerLignes(lignes, table: table)
        return (disque, Bibliotheque(dossier: d))
    }

    @Test(arguments: ["protocols", "cognitive_aids"]) func uneSeuleEcriture(_ table: String) {
        let (disque, relu) = jouer(table, coupe: .max)
        #expect(disque.noms.filter { $0 == "versions.json" }.count == 1, "\(disque.noms.count) écritures")
        #expect(disque.noms.first == "versions.json")
        #expect(relu.versions.filter { $0.donnees["title"].chaine?.hasPrefix("Avant") == true }.count == 40)
    }

    /// L'app tuée à n'importe quelle écriture : ce qui a été remplacé sur le disque a sa copie.
    @Test(arguments: ["protocols", "cognitive_aids"], 0...3) func coupeNImporteOu(_ table: String, _ k: Int) {
        let (_, relu) = jouer(table, coupe: k)
        let els = (table == "protocols" ? relu.protocoles.map(\.commun) : relu.aides.map(\.commun)).filter { $0.titre.hasPrefix("Av") || $0.titre.hasPrefix("Ap") }
        #expect(els.count == 40)
        for c in els where c.titre.hasPrefix("Après") { #expect(!relu.versions(de: c.id).isEmpty, "\(c.titre) remplacé sans copie") }
    }
}
