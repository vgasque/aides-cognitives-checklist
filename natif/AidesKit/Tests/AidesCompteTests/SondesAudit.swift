import Foundation
import Testing
import AidesModele
@testable import AidesMoteur
@testable import AidesBibliotheque
@testable import AidesCompte

/// Les défauts trouvés par l'audit du 31/12/2026, chacun reproduit avant sa correction.
@Suite("Audit du 31/12/2026") @MainActor struct SondesAudit {
    let t0 = Date(timeIntervalSince1970: 1_700_000_000)
    func t(_ s: Double) -> Date { t0.addingTimeInterval(s) }
    func app(_ s: FauxServeur, _ d: URL) async throws -> (Bibliotheque, Compte, Synchronisation) {
        let b = Bibliotheque(dossier: d); let k = Compte(transport: s, coffre: CoffreMemoire())
        try await k.verifierCode("v@exemple.fr", "12345678"); return (b, k, Synchronisation(compte: k, bibliotheque: b))
    }

    /// Une dose comptée par une coche, retirée du journal, puis l'étape décochée : le compte ne perd pas deux doses.
    @Test func retirerPuisDecocherNeCompteQuUneFois() throws {
        let acr = try #require(Exemples.aides().first { $0.commun.code == "ACR" })
        var s = Session(aide: acr, debut: t0)
        let c = try #require(acr.compteurs.first { c in acr.items.contains { $0.compte == c.id } })
        let b = try #require(acr.blocs.first { b in acr.items(du: b).contains { $0.compte == c.id } })
        let la = s.allerA(b.id, aide: acr, t: t(1)); #expect(la)
        let i = try #require(acr.items(du: b).firstIndex { $0.compte == c.id })
        s.incrementer(c.id, aide: acr, t: t(2))
        s.incrementer(c.id, aide: acr, t: t(100))
        s.basculer(i, aide: acr, t: t(200))
        #expect(s.compteurs[c.id] == c.depart + 3 * c.pas)
        let e = try #require(s.journal.last { $0.coche != nil })
        s.annuler(e.id, aide: acr, t: t(210))
        #expect(s.compteurs[c.id] == c.depart + 2 * c.pas)
        #expect(!s.estCochee(i), "la case dit encore fait")
        if s.estCochee(i) { s.basculer(i, aide: acr, t: t(220)) }
        #expect(s.compteurs[c.id] == c.depart + 2 * c.pas, "deux gestes retirés pour un")
        #expect(s.journal.filter { $0.ref == .compteur(c.id) && $0.annuleLe == nil }.count == 2)
    }

    /// « Vu », puis « Relancer » : la seconde échéance doit de nouveau demander « Vu ».
    @Test func relancerApresVuSonneDeNouveau() throws {
        let ana = try #require(Exemples.aides().first { $0.commun.code == "ANA" })
        let m = try #require(ana.minuteurs.first { !$0.boucle && $0.nature == .cycle })
        var s = Session(aide: ana, debut: t0)
        s.demarrer(m.id, t: t0)
        let p = Double(m.secondes)
        s.avancer(aide: ana, t: t(p + 1)); s.acquitter(m.id)
        s.remettre(m.id); s.demarrer(m.id, t: t(p + 10))
        s.avancer(aide: ana, t: t(2 * p + 11))
        #expect(s.estEchu(m.id, aide: ana))
        #expect(s.minuteurs[m.id]?.vu == false, "échéance muette à l'écran")
    }

    /// Une aide supprimée ou modifiée ailleurs ne change pas sous sa session vive.
    @Test func laSessionViveGardeSonAide() async throws {
        let s = FauxServeur(), (b, _, y) = try await app(s, dossierNeuf())
        var a = try #require(Exemples.aides().first); a.commun.id = "fx1"; a.commun.modifieLe = 1000
        b.enregistrer(a); await y.passer()
        _ = b.demarrer(a)
        let n = a.blocs.count
        var m = a; m.blocs = Array(a.blocs.prefix(1)); m.commun.modifieLe = Date.now.timeIntervalSince1970 * 1000 + 1000
        _ = b.appliquerLignes([Synchro.ligne(.aide(m), proprietaire: "u1")], table: "cognitive_aids")
        #expect(b.aideEnSession("fx1")?.blocs.count == n, "les blocs ont changé en pleine session")
        _ = b.appliquerLignes([Synchro.ligneTombe(id: "fx1", .init(table: "cognitive_aids", bibliotheque: nil, le: Date.now.timeIntervalSince1970 * 1000 + 5000), proprietaire: "u1")], table: "cognitive_aids")
        #expect(b.aideEnSession("fx1") != nil, "l'aide de la session a disparu")
    }

    /// Une synchro tombée en panne se rejoue d'elle-même : pas pendant une session.
    @Test func laRepriseAttendLaFinDeLaSession() async throws {
        let s = FauxServeur(), (b, _, y) = try await app(s, dossierNeuf())
        var a = try #require(Exemples.aides().first); a.commun.id = "fx1"; b.enregistrer(a)
        y.premiereReprise = 0.2
        s.sous { s.horsLigne = true }
        await y.passer()
        s.sous { s.horsLigne = false }
        _ = b.demarrer(a)
        let n = s.sous { s.appels.count }
        try await Task.sleep(for: .milliseconds(600))
        #expect(s.sous { s.appels.count } == n, "la synchro tourne en session")
    }

    /// Se déconnecter pendant un rafraîchissement du jeton : on reste déconnecté.
    @Test func deconnecterPendantLeRafraichissement() async throws {
        let s = FauxServeur(), k = Compte(transport: s, coffre: CoffreMemoire())
        try await k.verifierCode("v@exemple.fr", "12345678")
        s.sous { s.apresMotif = "/auth/v1/token"; s.apresListe = { await k.deconnecter() } }
        _ = await k.rafraichir()
        #expect(!k.connecte, "reconnecté après « Se déconnecter »")
    }

    /// Une copie reçue d'un appareil en avance d'horloge : la modification d'ici doit tenir.
    @Test func modifierUnProtocoleVenuDuFutur() async throws {
        let s = FauxServeur(), (b, _, y) = try await app(s, dossierNeuf())
        var p = Protocole.vierge(); p.commun.titre = "P"; p.texte = "avant"; b.enregistrer(p); await y.passer()
        p = try #require(b.protocole(p.id)); p.commun.modifieLe = Date.now.timeIntervalSince1970 * 1000 + 600_000
        s.sous { s.tables["protocols"]![p.id] = Synchro.ligne(.protocole(p), proprietaire: "u1") }
        await y.passer()
        p = try #require(b.protocole(p.id)); p.texte = "après"; b.enregistrer(p); await y.passer()
        #expect(b.protocole(p.id)?.texte == "après", "la modification a été écrasée")
        #expect(s.sous { s.tables["protocols"]![p.id]!["data"]["body"].chaine } == "après")
    }
    @Test func modifierUneAideVenueDuFutur() async throws {
        let s = FauxServeur(), (b, _, y) = try await app(s, dossierNeuf())
        var a = Aide.vierge(); a.commun.titre = "avant"; b.enregistrer(a); await y.passer()
        a = try #require(b.aide(a.id)); a.commun.modifieLe = Date.now.timeIntervalSince1970 * 1000 + 600_000
        s.sous { s.tables["cognitive_aids"]![a.id] = Synchro.ligne(.aide(a), proprietaire: "u1") }
        await y.passer()
        a = try #require(b.aide(a.id)); a.commun.titre = "après"; a.commun.modifieLe = Date.now.timeIntervalSince1970 * 1000
        b.enregistrer(a); await y.passer()
        #expect(b.aide(a.id)?.commun.titre == "après", "la modification a été écrasée")
    }

    /// Importer « Remplacer » un fichier plus ancien : la synchro suivante ne défait pas l'import.
    @Test func importRemplacerTientALaSynchro() async throws {
        let s = FauxServeur(), (b, _, y) = try await app(s, dossierNeuf())
        var a = Aide.vierge(); a.commun.titre = "du fichier"; a.commun.modifieLe = 1_600_000_000_000
        let vieux = a.json
        a.commun.titre = "actuelle"; a.commun.modifieLe = Date.now.timeIntervalSince1970 * 1000
        b.enregistrer(a); await y.passer()
        let lot = Echange.Lot(fiches: [vieux], protocoles: [], categories: [], memeEspace: true, documents: [:])
        _ = b.importer(lot, garder: ["f:0"], remplacer: ["f:0"])
        #expect(b.aide(a.id)?.commun.titre == "du fichier")
        await y.passer()
        #expect(b.aide(a.id)?.commun.titre == "du fichier", "l'import a été défait par la synchro")
        #expect(s.sous { s.tables["cognitive_aids"]![a.id]!["data"]["title"].chaine } == "du fichier")
    }

    /// Des réglages illisibles se mettent de côté, comme les autres fichiers.
    @Test func reglagesIllisiblesMisDeCote() throws {
        let d = dossierNeuf(); let b = Bibliotheque(dossier: d)
        _ = b.creerCollection("Mes gardes")
        let f = d.appendingPathComponent("preferences.json")
        try Data("{\"colls\":[{\"id\":".utf8).write(to: f)
        let b2 = Bibliotheque(dossier: d)
        #expect(b2.illisibles.contains("preferences.json"), "réglages écrasés sans copie ni mot")
        #expect(try FileManager.default.contentsOfDirectory(atPath: d.path).contains { $0.hasPrefix("preferences.illisible-") })
    }

    /// Une session dont l'aide a disparu du fichier des aides ne disparaît pas sans trace.
    @Test func sessionSansAideGardeeDansLHistorique() throws {
        let d = dossierNeuf(); let b = Bibliotheque(dossier: d)
        let a = try #require(b.aides.first); let s = b.demarrer(a)
        try Data("[]".utf8).write(to: d.appendingPathComponent("aides.json"))
        let b2 = Bibliotheque(dossier: d)
        #expect(b2.historique.contains { $0.id == s.id } || b2.sessions[a.id] != nil, "session perdue")
    }

    /// Une session trop lourde pour le poignet : le miroir part vide, l'ancien ne reste pas affiché.
    @Test func miroirTropLourdPartVide() throws {
        var a = try #require(Exemples.aides().first)
        for i in a.items.indices { a.items[i].faire = String(repeating: "x", count: 4000) }
        let m = MiroirMontre.de([(Session(aide: a, debut: t0), a)])
        let d = try #require(m.donnees(), "rien ne part : la montre garde l'ancien miroir")
        #expect(MiroirMontre.lu(d).entrees.isEmpty)
    }

    /// Partir pendant qu'un cycle est en route : le dernier geste et le départ arrivent quand même au serveur.
    @Test func quitterPendantUnEnvoiEnvoieLeReste() async throws {
        let s = RelaisLentAudit(), k = Compte(transport: s, coffre: CoffreMemoire()), r = Relais(compte: k)
        try await r.rejoindre(code: "ABCDEFGH", role: "IDE")
        r.emettre("mark", ["id": "x"])
        let c = Task { await r.cycle() }
        try await Task.sleep(for: .milliseconds(20))
        r.emettre("mark", ["id": "y"])
        await r.quitter()
        _ = await c.value
        #expect(s.genres == ["mark", "mark", "detach"])
        #expect(r.mode == .off)
    }

    /// Quitter ou arrêter le partage pendant qu'un envoi est en route.
    @Test func arreterPendantUnEnvoiNeCasseRien() async throws {
        let s = RelaisLentAudit(), k = Compte(transport: s, coffre: CoffreMemoire()), r = Relais(compte: k)
        try await r.rejoindre(code: "ABCDEFGH", role: "IDE")
        r.emettre("mark", ["id": "x"]); r.detacher()
        #expect(!r.file.isEmpty)
        let c = Task { await r.cycle() }
        try await Task.sleep(for: .milliseconds(20))
        r.arreter()
        _ = await c.value
        #expect(r.mode == .off && r.statut == "off" && r.participants.isEmpty)
    }
}

final class RelaisLentAudit: Transport, @unchecked Sendable {
    private let verrou = NSLock()
    private var _genres: [String] = []
    var genres: [String] { verrou.withLock { _genres } }
    func envoyer(_ r: Requete, a serveur: Serveur) async throws -> Reponse {
        let j: JSON
        if r.chemin.hasSuffix("share_push"), let c = r.corps, let e = JSON.lire(c)?["p_events"].tableau {
            let g = e.compactMap { $0["kind"].chaine }
            verrou.withLock { _genres += g }
        }
        if r.chemin.hasSuffix("share_join") { j = ["ok": true, "share": "sh1", "secret": "s", "me": "p2", "role": "scribe", "fiche": ["id": "f1"]] }
        else { try await Task.sleep(for: .milliseconds(80)); j = ["ok": true, "status": "active", "seq": 0, "n_events": 0, "participants": [["id": "p1", "label": "IDE", "role": "lead", "owner": true]], "events": []] }
        return Reponse(statut: 200, corps: j.ecrire())
    }
}
