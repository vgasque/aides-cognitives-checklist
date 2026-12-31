import Foundation
import Testing
import AidesModele
import AidesMoteur
@testable import AidesBibliotheque
@testable import AidesCompte

/// LE MÊME PARCOURS DEVANT UN VRAI SUPABASE DE TEST (A2085) : la porte d'entrée, l'identité et le stockage sont les siens, plus
/// notre serveur local. Rien n'est écrit ici de l'adresse ni des comptes : ils viennent de l'environnement.
///   REEL_URL, REEL_CLE ; REEL_A et REEL_B : les fichiers des sessions (la réponse de `/auth/v1/verify`), réécrits à chaque
///   rotation du jeton ; REEL_FIN=1 : supprimer les deux comptes à la fin.
/// Deux comptes d'essai seulement, sur des éléments à identifiant neuf : rien d'autre de la base n'est lu ni écrit.
private let env = ProcessInfo.processInfo.environment

struct CoffreFichier: CoffreSession {
    let chemin: String
    func lire() -> Data? { FileManager.default.contents(atPath: chemin) }
    func ecrire(_ d: Data?) { if let d { try? d.write(to: URL(fileURLWithPath: chemin), options: .atomic) } else { try? FileManager.default.removeItem(atPath: chemin) } }
}

/// Le réseau d'ici coupe une connexion sur trois avant qu'elle parte : une panne en moins
/// d'une demi-seconde n'est pas partie, on la redemande ; une plus longue reste une panne.
struct TransportTenace: Transport {
    func envoyer(_ r: Requete, a serveur: Serveur) async throws -> Reponse {
        for _ in 0..<12 {
            let t = Date.now
            do { return try await TransportURLSession().envoyer(r, a: serveur) }
            catch let e as ErreurServeur where e.statut == nil && !Task.isCancelled && Date.now.timeIntervalSince(t) < 0.5 { try await Task.sleep(for: .milliseconds(400)) }
        }
        return try await TransportURLSession().envoyer(r, a: serveur)
    }
}

@MainActor @Suite("Devant un vrai Supabase", .serialized, .enabled(if: env["REEL_URL"] != nil)) struct SondesServeurReel {
    static let s = Serveur(url: URL(string: env["REEL_URL"] ?? "http://localhost")!, cle: env["REEL_CLE"] ?? "")

    /// Un appareil du compte A ou B ; ce que le serveur refuse se voit dans `sy.etat`.
    @MainActor final class Appareil {
        let k: Compte, b: Bibliotheque, sy: Synchronisation, nom: String
        init(_ nom: String, _ compte: String) throws {
            self.nom = nom
            k = Compte(serveur: SondesServeurReel.s, transport: TransportTenace(), coffre: CoffreFichier(chemin: try #require(env["REEL_" + compte])))
            try #require(k.connecte, "session \(compte)")
            b = Bibliotheque(dossier: FileManager.default.temporaryDirectory.appendingPathComponent("reel-" + UUID().uuidString))
            sy = Synchronisation(compte: k, bibliotheque: b)
        }
        func passer(_ n: Int = 1, _ ou: String) async {
            for _ in 0..<n { await sy.passer() }
            if case .ok = sy.etat {} else { Issue.record("\(nom), \(ou) : \(sy.etat)") }
        }
    }
    static func ms() -> Double { Date.now.timeIntervalSince1970 * 1000 }
    static let image = "data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=="

    @Test func a_toutVaEtVient() async throws {
        let a = try Appareil("téléphone", "A"), z = try Appareil("ordinateur", "A")
        await a.passer(2, "premier passage"); await z.passer(2, "premier passage")
        a.b.suivreHistorique(true); z.b.suivreHistorique(true)
        let cat = try #require(a.b.creerCategorie("Essai \(Int.random(in: 0..<9999))"))
        var x = Aide.vierge(id: Identifiant.nouveau("f")); x.commun.titre = "Aide « d’été », 100 %"; x.commun.categorie = cat.id; x.blocs[0].titre = "Bloc"
        guard case .success(let pdf) = a.b.joindreDocument(Data("%PDF-1.4 essai".utf8), nom: "a.pdf", deja: 0) else { Issue.record("pdf"); return }
        x.commun.documents = [pdf]; x.commun.modifieLe = Self.ms(); a.b.enregistrer(x)
        var p = Protocole.vierge(id: Identifiant.nouveau("p")); p.commun.titre = "Protocole d’essai"; p.texte = "Texte"
        _ = p.ajouterImage(Self.image, l: 1, h: 1); a.b.enregistrer(p)
        a.b.ecrireNote(x.id, "ma note"); a.b.ajouterTache(ElementSuivi(ent: x.id, corps: "ma tâche"))
        _ = a.b.basculerEpingle(x.id)
        _ = a.b.demarrer(a.b.aide(x.id)!); a.b.modifier(a.b.aide(x.id)!) { $0.horodater("geste", t: .now) }; a.b.terminer(a.b.aide(x.id)!)
        await a.passer(2, "envoi"); await z.passer(2, "réception")
        #expect(z.b.aide(x.id)?.commun.titre == x.commun.titre && z.b.categorie(z.b.aide(x.id)?.commun.categorie ?? "")?.nom == cat.nom)
        #expect(z.b.document(pdf.id) == a.b.document(pdf.id) && z.b.document(pdf.id) != nil, "le PDF")
        #expect(z.b.protocole(p.id)?.commun.images.first?.donnees.hasPrefix("data:image/png") == true, "l'image")
        #expect(z.b.notePerso(x.id) == "ma note" && z.b.suivi.contains { $0.corps == "ma tâche" && $0.ent == x.id } && z.b.estEpingle(x.id))
        #expect(z.b.historique.contains { $0.aideId == x.id }, "la session terminée")
        // Modifiée hors ligne des deux côtés : la plus récente gagne partout, l'autre est dite.
        var y = z.b.aide(x.id)!; y.commun.titre = "Ordinateur"; y.commun.modifieLe = Self.ms(); z.b.enregistrer(y)
        var v = a.b.aide(x.id)!; v.commun.titre = "Téléphone, après"; v.commun.modifieLe = Self.ms() + 50; a.b.enregistrer(v)
        await a.passer(1, "conflit"); await z.passer(2, "conflit"); await a.passer(1, "conflit")
        #expect(z.b.aide(x.id)?.commun.titre == "Téléphone, après" && a.b.aide(x.id)?.commun.titre == "Téléphone, après" && !z.sy.conflits.isEmpty)
        // La corbeille, aller et retour ; puis tout s'efface.
        z.b.supprimer([p.id]); await z.passer(1, "corbeille"); await a.passer(1, "corbeille")
        #expect(a.b.protocole(p.id)?.commun.supprimeLe != nil)
        _ = a.b.restaurer(p.id); await a.passer(1, "reprise"); await z.passer(1, "reprise")
        #expect(z.b.protocole(p.id)?.commun.supprimeLe == nil)
        // Le jeton tourne sans déconnecter.
        let j = a.k.session?.jeton; #expect(await a.k.rafraichir() && a.k.session?.jeton != j); await a.passer(1, "jeton neuf")
    }

    @Test func b_uneBibliothequeADeux() async throws {
        let a = try Appareil("A", "A"), b = try Appareil("B", "B")
        await a.passer(2, "premier passage"); await b.passer(2, "premier passage")
        let nom = "Essai \(Int.random(in: 0..<99999))", eb = try #require(b.k.session?.email)
        let c = CreationBibliotheque(compte: a.k); await c.charger()
        try #require(c.peutCreer == true, "A n'a pas le droit de créer une bibliothèque")
        guard case .creee(_, let non) = await c.creer(nom, invites: [eb], role: "viewer"), non.isEmpty else { Issue.record("création ou invitation refusée"); return }
        await a.passer(2, "créée"); await b.passer(1, "invité")
        let lib = try #require(a.b.envoi.partagees.first { $0.nom == nom }), i = try #require(b.sy.invitations.first { $0.nom == nom })
        _ = await b.sy.repondre(i, accepter: true)
        guard case .success(let pdf) = a.b.joindreDocument(Data("%PDF-1.4 equipe".utf8), nom: "equipe.pdf", deja: 0) else { Issue.record("pdf"); return }
        var x = Aide.vierge(id: Identifiant.nouveau("f")); x.commun.titre = "Partagée"; x.commun.bibliotheque = lib.id; x.commun.statut = .validee; x.commun.documents = [pdf]; x.commun.modifieLe = Self.ms(); a.b.enregistrer(x)
        var d = Aide.vierge(id: Identifiant.nouveau("f")); d.commun.titre = "Brouillon"; d.commun.bibliotheque = lib.id; d.commun.statut = .brouillon; d.commun.modifieLe = Self.ms(); a.b.enregistrer(d)
        await a.passer(2, "publiée")
        // Une note et un texte pour la bibliothèque, un trait pour soi : B lit les deux premiers, jamais le troisième.
        var st = a.b.annotations(de: pdf.id); let t = Self.ms()
        var n = Annotation(id: Identifiant.nouveau("an"), t: "note", p: 0, at: t); n.tx = "Note d’équipe"; n.r = [40, 40, 20, 20]; n.s = lib.id
        var e = Annotation(id: Identifiant.nouveau("an"), t: "txt", p: 0, at: t); e.tx = "Texte d’équipe"; e.r = [40, 90, 120, 20]; e.s = lib.id
        var m = Annotation(id: Identifiant.nouveau("an"), t: "txt", p: 0, at: t); m.tx = "Pour moi"; m.r = [40, 140, 120, 20]
        for q in [n, e, m] { st.a[q.id] = q; st.d[q.id] = t }
        a.b.enregistrerAnnotations(st, de: pdf.id); await a.passer(2, "annotée"); await b.passer(3, "reçue")
        #expect(b.b.aide(x.id)?.commun.titre == "Partagée" && b.b.aide(d.id) == nil, "un lecteur n'a pas le brouillon")
        #expect(b.b.document(pdf.id) != nil, "le PDF de l'équipe")
        let rb = b.b.annotations(de: pdf.id)
        #expect(rb.a[n.id]?.tx == "Note d’équipe" && rb.a[e.id]?.tx == "Texte d’équipe" && rb.a[m.id] == nil)
        #expect(a.b.annotations(de: pdf.id).d.isEmpty, "rien ne reste en attente")
        // B devient éditeur : le brouillon arrive, ce qu'il écrit arrive chez A.
        let g = GestionBibliotheque(compte: a.k, id: lib.id, nom: lib.nom); await g.charger()
        _ = await g.poserRole(try #require(g.acceptes.first { $0.email == eb }), "editor"); await b.passer(2, "éditeur")
        #expect(b.b.aide(d.id) != nil)
        var y = b.b.aide(x.id)!; y.commun.titre = "Par B"; y.commun.modifieLe = Self.ms(); b.b.enregistrer(y); await b.passer(1, "écrit"); await a.passer(1, "lit")
        #expect(a.b.aide(x.id)?.commun.titre == "Par B")
        await g.charger(); _ = await g.retirer(try #require(g.acceptes.first { $0.email == eb })); await b.passer(2, "retiré")
        #expect(!b.b.envoi.partagees.contains { $0.id == lib.id } && b.b.aide(x.id)?.commun.bibliotheque != lib.id)
        await g.charger(); _ = await g.supprimer(); await a.passer(2, "supprimée")
        #expect(!a.b.envoi.partagees.contains { $0.id == lib.id })
    }

    @Test func c_uneSessionPartagee() async throws {
        let h = try Appareil("hôte", "A"); await h.passer(1, "hôte")
        let aide = try #require(h.b.aides.first { $0.commun.code == "ACR" }); _ = h.b.demarrer(aide)
        let r = Relais(compte: h.k); try await r.heberger(session: h.b.session(pour: aide)!, aide: aide.json)
        #expect(r.codeJusqua - Self.ms() > 60_000 && r.codeJusqua - Self.ms() < 180_000, "le code dure deux minutes : \(r.codeJusqua - Self.ms())")
        let bi = Bibliotheque(dossier: FileManager.default.temporaryDirectory.appendingPathComponent("reel-" + UUID().uuidString))
        let i = Relais(compte: Compte(serveur: Self.s, transport: TransportTenace(), coffre: CoffreMemoire()))
        try await i.rejoindre(code: try #require(r.code), role: "Renfort")
        let copie = Migration.aide(try #require(i.fiche)); bi.enregistrer(copie); _ = bi.demarrer(copie)
        func tour(_ n: Int) async { for _ in 0..<n { await r.tour(h.b); await i.tour(bi) } }
        await tour(2); let inv = try #require(r.participants.first { !$0.hote })
        h.b.modifier(aide) { _ = $0.basculer(0, aide: aide, t: .now); if let c = aide.compteurs.first { $0.incrementer(c.id, aide: aide, t: .now) } }
        await tour(3)
        #expect(bi.session(pour: copie)?.coches == h.b.session(pour: aide)?.coches && bi.session(pour: copie)?.compteurs == h.b.session(pour: aide)?.compteurs)
        #expect(r.proposerMain(inv.id)); await tour(2); #expect(i.mainOfferte && i.prendreMain()); await tour(3); #expect(i.role == "lead")
        await r.retirer(inv.id); await tour(2); #expect(i.statut == "revoked")
        await r.terminer(); h.b.terminer(aide)
    }

    /// La fin : les deux comptes d'essai s'en vont, avec tout ce qu'ils ont écrit.
    @Test(.enabled(if: env["REEL_FIN"] != nil)) func z_lesComptesSeSuppriment() async throws {
        for c in ["B", "A"] {
            let p = try Appareil(c, c); try await p.k.supprimerLeCompte(); #expect(!p.k.connecte)
        }
    }
}
