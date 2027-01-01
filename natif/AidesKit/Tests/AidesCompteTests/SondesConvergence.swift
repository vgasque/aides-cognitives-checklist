import Foundation
import Testing
import AidesModele
import AidesMoteur
import AidesBibliotheque
@testable import AidesCompte

/// LA CONVERGENCE (second audit) : un hôte et deux invités agissent au hasard, le réseau perd des réponses, un geste tombe
/// pendant l'aller-retour ; quand tout se calme, les trois écrans disent la même chose. Hasard à graine fixe : un échec se
/// rejoue.
fileprivate struct Hasard: RandomNumberGenerator {
    var e: UInt64
    mutating func next() -> UInt64 {
        e &+= 0x9E37_79B9_7F4A_7C15
        var z = e
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

/// Un réseau qui perd : l'appel ne part pas, ou il arrive et sa réponse se perd ; et une main qui agit pendant ce temps.
fileprivate final class ReseauDur: Transport, @unchecked Sendable {
    let vrai: any Transport
    var perdAvant = false, perdApres = false
    var pendant: (@MainActor () -> Void)?
    /// Le temps que prend un trajet (aller, puis retour) sur une horloge d'essai.
    var trajet: (() -> Void)?
    init(_ v: any Transport) { vrai = v }
    func envoyer(_ r: Requete, a s: Serveur) async throws -> Reponse {
        trajet?(); defer { trajet?() }
        if perdAvant { perdAvant = false; throw ErreurServeur(statut: nil, message: "coupé") }
        let rep = try await vrai.envoyer(r, a: s)
        if let g = pendant { pendant = nil; await g() }
        if perdApres { perdApres = false; throw ErreurServeur(statut: nil, message: "réponse perdue") }
        return rep
    }
}

@Suite("Sondes · convergence du partage") @MainActor struct SondesConvergence {
    @MainActor fileprivate final class Poste {
        let nom: String, b: Bibliotheque, r: Relais, reseau: ReseauDur
        var aide: Aide
        init(_ nom: String, _ srv: FauxRelais, _ aide: Aide) {
            self.nom = nom; self.aide = aide
            b = Bibliotheque(dossier: dossierNeuf())
            reseau = ReseauDur(srv)
            r = Relais(compte: Compte(transport: reseau, coffre: CoffreMemoire()))
        }
        var pli: PliPartage { PliPartage(session: b.session(pour: aide)!) }
    }

    private func geste(_ p: Poste, _ h: inout Hasard, _ t: Date, conduit: Bool) {
        let a = p.aide, n = Int.random(in: 0..<(conduit ? 12 : 8), using: &h)
        let k = Int.random(in: 0..<8, using: &h)
        let m = a.minuteurs.first?.id ?? "", c = a.compteurs.first?.id ?? ""
        p.b.modifier(a) { s in
            switch n {
            case 0, 1, 2:
                if conduit || !s.estCochee(k) { _ = s.basculer(k, aide: a, t: t) }
            case 3: s.incrementer(c, aide: a, t: t)
            case 4: s.demarrer(m, t: t)
            case 5: s.pause(m, t: t)
            case 6: s.horodater("libre", t: t)
            case 7: _ = s.continuer(aide: a, t: t) || s.choisir(k % 2, aide: a, t: t)
            case 8: s.decrementer(c, aide: a)
            case 9: s.relancer(m, t: t)
            case 10: if let e = s.journal.last { s.annuler(e.id, aide: a, t: t) }
            default: _ = s.reprendre(aide: a, t: t)
            }
        }
    }

    /// Ce que les trois écrans doivent dire pareil. L'ordre du journal et les heures d'arrêt (posées par le pli) n'en sont pas.
    private func ecart(_ x: PliPartage, _ y: PliPartage) -> String {
        var o: [String] = []
        if x.checked != y.checked { o.append("coches \(x.checked.symmetricDifference(y.checked).sorted())") }
        if x.counters != y.counters { o.append("compteurs \(x.counters) ≠ \(y.counters)") }
        for (k, a) in x.timers { let b = y.timers[k]
            if a.running != b?.running || a.cycles != b?.cycles || abs(a.elapsedMs - (b?.elapsedMs ?? -9)) > 1 || abs(a.anchor - (b?.anchor ?? -9)) > 500 { o.append("minuteur \(k) \(a) ≠ \(String(describing: b))") } }
        if x.nav != y.nav || x.navSeq != y.navSeq { o.append("chemin \(x.nav.suffix(3)) ≠ \(y.nav.suffix(3))") }
        let ax = Dictionary(uniqueKeysWithValues: x.events.map { ($0.id, $0.voidAt != nil) }), ay = Dictionary(uniqueKeysWithValues: y.events.map { ($0.id, $0.voidAt != nil) })
        if ax != ay { o.append("journal \(ax.count) ≠ \(ay.count)") }
        return o.joined(separator: " ; ")
    }

    private func partie(_ graine: UInt64, pertes: Bool, pendant: Bool, faux: Bool) async throws -> String {
        var h = Hasard(e: graine)
        let srv = FauxRelais(); srv.vive = true
        let lot = Exemples.aides()
        let hote = Poste("hôte", srv, lot.first { $0.commun.code == "ACR" }!)
        hote.aide = try #require(hote.b.aides.first { $0.commun.code == "ACR" })
        _ = hote.b.demarrer(hote.aide)
        hote.r.horloge = { Date.now.timeIntervalSince1970 * 1000 }
        try await hote.r.heberger(session: hote.b.session(pour: hote.aide)!, aide: hote.aide.json)
        var postes = [hote]
        for i in 0..<2 {
            let p = Poste("invité \(i)", srv, hote.aide)
            if i > 0 { srv.code = "ABCD2345" }
            try await p.r.rejoindre(code: "ABCD2345", role: "IDE")
            srv.parts[i + 1].role = "lead"
            p.aide = Migration.aide(try #require(p.r.fiche))
            p.b.enregistrer(p.aide); _ = p.b.demarrer(p.aide)
            postes.append(p)
        }
        for _ in 0..<3 { for p in postes { await p.r.tour(p.b) } }
        var t = Date.now
        for _ in 0..<40 {
            let p = postes.randomElement(using: &h)!
            t += Double.random(in: 0.1...20, using: &h)
            if Bool.random(using: &h) { geste(p, &h, t, conduit: true) }
            if pertes, Int.random(in: 0..<6, using: &h) == 0 { if Bool.random(using: &h) { p.reseau.perdAvant = true } else { p.reseau.perdApres = true } }
            if pendant, Int.random(in: 0..<4, using: &h) == 0 {
                var h2 = Hasard(e: h.next()); let q = p, t2 = t
                p.reseau.pendant = { geste(q, &h2, t2, conduit: true) }
            }
            if faux, Int.random(in: 0..<15, using: &h) == 0 { p.r.diverger("sonde") }
            if Int.random(in: 0..<3, using: &h) > 0 { await p.r.tour(p.b) }
        }
        for p in postes { p.reseau.perdAvant = false; p.reseau.perdApres = false; p.reseau.pendant = nil }
        for _ in 0..<6 { for p in postes { await p.r.tour(p.b) } }
        for p in postes.dropFirst() {
            let e = ecart(hote.pli, p.pli)
            if !e.isEmpty { return "graine \(graine), \(p.nom) : \(e)" }
        }
        return ""
    }

    @Test(arguments: [(false, false, false), (true, false, false), (false, true, false), (false, false, true), (true, true, true)])
    func lesEcransDisentLaMemeChose(_ c: (Bool, Bool, Bool)) async throws {
        var ko: [String] = []
        for g in 1...12 { let e = try await partie(UInt64(g), pertes: c.0, pendant: c.1, faux: c.2); if !e.isEmpty { ko.append(e) } }
        #expect(ko.isEmpty, "\(ko.count) parties sur 12 divergent :\n\(ko.prefix(5).joined(separator: "\n"))")
    }

    /// Un appareil dont l'horloge avance de 30 s lit le même temps écoulé que l'hôte (l'ancre voyage en heure du serveur).
    @Test func deuxHorlogesDifferentesLeMemeCycle() async throws {
        let srv = FauxRelais(), avance: Double = 30_000
        srv.vive = true
        let hote = Poste("hôte", srv, Exemples.aides()[0])
        hote.aide = try #require(hote.b.aides.first { $0.commun.code == "ACR" })
        _ = hote.b.demarrer(hote.aide)
        try await hote.r.heberger(session: hote.b.session(pour: hote.aide)!, aide: hote.aide.json)
        let invite = Poste("invité", srv, hote.aide)
        invite.r.horloge = { Date.now.timeIntervalSince1970 * 1000 + avance }
        try await invite.r.rejoindre(code: "ABCD2345", role: "IDE")
        invite.aide = Migration.aide(try #require(invite.r.fiche))
        invite.b.enregistrer(invite.aide); _ = invite.b.demarrer(invite.aide)
        for _ in 0..<2 { await hote.r.tour(hote.b); await invite.r.tour(invite.b) }
        let m = try #require(hote.aide.minuteurs.first?.id), t = Date.now
        hote.b.modifier(hote.aide) { $0.demarrer(m, t: t) }
        await hote.r.tour(hote.b); await invite.r.tour(invite.b)
        let lu = try #require(invite.b.session(pour: invite.aide)).ecoule(m, t: t.addingTimeInterval(60 + avance / 1000))
        #expect(abs(lu - 60) < 1, "l'invité lit \(lu) s au lieu de 60")
        // Un tour de plus ne bouge rien : ses alarmes ne se reposent pas.
        let avant = invite.b.session(pour: invite.aide)?.minuteurs[m]?.depuis
        hote.b.modifier(hote.aide) { $0.horodater("x", t: t) }
        await hote.r.tour(hote.b); await invite.r.tour(invite.b)
        #expect(invite.b.session(pour: invite.aide)?.minuteurs[m]?.depuis == avant)
    }

    /// L'heure du serveur se mesure sur l'aller-retour qui la rapporte : comptée depuis l'envoi précédent, elle se décalait
    /// de la durée de cet envoi, et l'écart allait dans l'ancre des minuteurs.
    @Test func lHeureDuServeurSeMesureSurSonPropreTrajet() async throws {
        let srv = FauxRelais(); srv.vive = false
        let hote = Poste("hôte", srv, Exemples.aides()[0])
        hote.aide = try #require(hote.b.aides.first { $0.commun.code == "ACR" })
        _ = hote.b.demarrer(hote.aide)
        hote.r.horloge = { srv.horloge }
        hote.reseau.trajet = { srv.horloge += 90 }
        try await hote.r.heberger(session: hote.b.session(pour: hote.aide)!, aide: hote.aide.json)
        for i in 0..<5 {
            hote.b.modifier(hote.aide) { $0.horodater("x\(i)", t: .now) }
            await hote.r.tour(hote.b)
        }
        #expect(abs(hote.r.decalage) <= 1, "même horloge, décalage mesuré : \(hote.r.decalage) ms")
    }

    /// L'hôte agit pendant un aller-retour perdu : son geste part au tour suivant. Il entrait dans la base sans être parti.
    @Test func unGesteDeLHotePendantUnAllerRetourPerduPart() async throws {
        let srv = FauxRelais()
        let hote = Poste("hôte", srv, Exemples.aides()[0])
        hote.aide = try #require(hote.b.aides.first { $0.commun.code == "ACR" })
        _ = hote.b.demarrer(hote.aide)
        try await hote.r.heberger(session: hote.b.session(pour: hote.aide)!, aide: hote.aide.json)
        await hote.r.tour(hote.b)
        hote.reseau.perdApres = true
        hote.reseau.pendant = { hote.b.modifier(hote.aide) { _ = $0.basculer(0, aide: hote.aide, t: .now) } }
        for _ in 0..<3 { await hote.r.tour(hote.b) }
        #expect(srv.evs.contains { $0["kind"].chaine == "check" }, "la coche n'a jamais atteint le fil")
    }
}

/// Deux appareils d'un même compte, au hasard : aides, protocoles, suppressions, restaurations, tâches, notes, accès
/// direct, collections ; réseau qui perd, geste pendant la synchro. Au calme, les deux disent la même chose, et rien de ce
/// qui a été écrit n'a disparu sans laisser une version.
@Suite("Sondes · convergence de la synchro") @MainActor struct SondesConvergenceSynchro {
    @MainActor fileprivate final class Appareil {
        let b = Bibliotheque(dossier: dossierNeuf()), reseau: ReseauDur, s: Synchronisation
        var ecrits: [String: String] = [:]   // le dernier titre écrit ici, par élément, pas encore passé par une synchro
        init(_ srv: FauxServeur) async throws {
            reseau = ReseauDur(srv)
            let k = Compte(transport: reseau, coffre: CoffreMemoire())
            try await k.verifierCode("v@exemple.fr", "12345678")
            s = Synchronisation(compte: k, bibliotheque: b)
            let ex = b.aides.map(\.id); b.supprimer(ex); b.effacer(ex)   // les exemples de chaque appareil lui sont propres
        }
        var etat: [String: String] {
            var r: [String: String] = [:]
            for a in b.aides { r["aide " + a.id] = a.commun.supprimeLe != nil ? "supprimée" : a.commun.titre + "|" + (a.commun.categorie ?? "") }
            for p in b.protocoles { r["protocole " + p.id] = p.commun.supprimeLe != nil ? "supprimé" : p.commun.titre + "|" + p.texte }
            for t in b.suivi { r["tâche " + t.id] = t.corps + "|" + ((t.fait ?? 0) > 0 ? "faite" : "") }
            for a in b.aides where !b.notePerso(a.id).isEmpty { r["note " + a.id] = b.notePerso(a.id) }
            r["accès direct"] = b.epingles.filter { b.element($0)?.commun.supprimeLe == nil && b.element($0) != nil }.sorted().joined(separator: ",")
            for c in b.collections { r["collection " + c.id] = c.nom + "|" + c.ids.sorted().joined(separator: ",") }
            return r
        }
    }

    private func geste(_ d: Appareil, _ h: inout Hasard, _ n: Int) {
        let b = d.b, t = Date.now.timeIntervalSince1970 * 1000
        let vives = b.aides.filter { $0.commun.supprimeLe == nil }, jetees = b.aides.filter { $0.commun.supprimeLe != nil }
        let protos = b.protocoles.filter { $0.commun.supprimeLe == nil }
        switch Int.random(in: 0..<14, using: &h) {
        case 0, 1, 2: if var a = vives.randomElement(using: &h) { a.commun.titre = "T\(n)"; a.commun.modifieLe = t; b.enregistrer(a); d.ecrits[a.id] = "T\(n)" }
        case 3: var a = Aide.vierge(); a.commun.titre = "N\(n)"; b.enregistrer(a); d.ecrits[a.id] = "N\(n)"
        case 4: if let a = vives.randomElement(using: &h) { b.supprimer([a.id]) }
        case 5: if let a = jetees.randomElement(using: &h) { _ = b.restaurer(a.id) }
        case 6: if let a = jetees.randomElement(using: &h) { b.effacer([a.id]); d.ecrits[a.id] = nil }
        case 7: if let a = vives.randomElement(using: &h) { b.ajouterTache(ElementSuivi(ent: a.id, type: .revoir, corps: "t\(n)")) }
        case 8: if let t = b.suivi.randomElement(using: &h) { b.basculerFait(t.id) }
        case 9: if let t = b.suivi.randomElement(using: &h) { b.supprimerSuivi(t.id) }
        case 10: if let a = vives.randomElement(using: &h) { b.ecrireNote(a.id, "n\(n)") }
        case 11: if let a = vives.randomElement(using: &h) { _ = b.basculerEpingle(a.id) }
        case 12: if let c = b.collections.randomElement(using: &h), let a = vives.randomElement(using: &h) { b.basculer([a.id], dans: c.id) } else { _ = b.creerCollection("C\(n)") }
        default:
            if var p = protos.randomElement(using: &h), Bool.random(using: &h) { p.texte = "texte \(n)"; p.commun.modifieLe = t; b.enregistrer(p) }
            else { var p = Protocole.vierge(); p.commun.titre = "P\(n)"; b.enregistrer(p) }
        }
    }

    private func partie(_ graine: UInt64, pertes: Bool, pendant: Bool) async throws -> String {
        var h = Hasard(e: graine), n = 0
        let srv = FauxServeur()
        var titresServeur: Set<String> = []
        func noter() { srv.sous { for l in srv.tables["cognitive_aids"]!.values { if let t = l["data"]["title"].chaine { titresServeur.insert(t) } } } }
        let ds = [try await Appareil(srv), try await Appareil(srv)]
        for d in ds { await d.s.passer() }
        for d in ds { await d.s.passer() }
        for _ in 0..<30 {
            let d = ds.randomElement(using: &h)!
            n += 1
            try await Task.sleep(for: .milliseconds(2))   // horloge : deux gestes ne tombent pas à la même milliseconde
            geste(d, &h, n)
            if pertes, Int.random(in: 0..<5, using: &h) == 0 { if Bool.random(using: &h) { d.reseau.perdAvant = true } else { d.reseau.perdApres = true } }
            if pendant, Int.random(in: 0..<3, using: &h) == 0 {
                var h2 = Hasard(e: h.next()); let m = n * 1000
                d.reseau.pendant = { self.geste(d, &h2, m) }
            }
            if Int.random(in: 0..<3, using: &h) == 0 { await d.s.passer(); noter() }
        }
        for d in ds { d.reseau.perdAvant = false; d.reseau.perdApres = false; d.reseau.pendant = nil }
        try await Task.sleep(for: .milliseconds(2))
        for _ in 0..<4 { for d in ds { await d.s.passer(); noter() } }
        let x = ds[0].etat, y = ds[1].etat
        var ko: [String] = []
        for k in Set(x.keys).union(y.keys).sorted() where x[k] != y[k] {
            // Effacée pour de bon ici, encore en corbeille là : voulu (la tombe garde la corbeille de l'autre).
            if (x[k] ?? "supprimée").hasPrefix("supprimé") && (y[k] ?? "supprimée").hasPrefix("supprimé") { continue }
            ko.append("\(k) : \(x[k] ?? "absent") ≠ \(y[k] ?? "absent")")
        }
        for d in ds { for (id, t) in d.ecrits {
            let ici = d.b.aide(id)?.commun.titre == t || d.b.versions(de: id).contains { $0.donnees["title"].chaine == t }
            if !ici && !titresServeur.contains(t) { ko.append("« \(t) » perdu") }
        } }
        for d in ds where !d.b.aEnvoyer.isEmpty { ko.append("reste \(d.b.aEnvoyer.count) à envoyer") }
        return ko.isEmpty ? "" : "graine \(graine) : " + ko.joined(separator: " ; ")
    }

    @Test(arguments: [(false, false), (true, false), (false, true), (true, true)])
    func lesDeuxAppareilsDisentLaMemeChose(_ c: (Bool, Bool)) async throws {
        var ko: [String] = []
        for g in 1...10 { let e = try await partie(UInt64(g), pertes: c.0, pendant: c.1); if !e.isEmpty { ko.append(e) } }
        #expect(ko.isEmpty, "\(ko.count) parties sur 10 divergent :\n\(ko.prefix(8).joined(separator: "\n"))")
    }

    /// Une note écrite ici hors ligne, une autre plus tard ailleurs : la plus ancienne écrasait la plus récente, sans un mot.
    /// A2109 (perte vue au Mac) : deux personnes modifient le même élément, la seconde sans avoir reçu la première. La plus
    /// récente reste, l'autre est gardée et dite. `quand` : le collègue a écrit avant ; entre la réception
    /// et l'envoi ; entre la relecture d'avant l'envoi et l'envoi lui-même (A2112, vu une fois au Mac).
    @Test(arguments: [(false, 0, 0), (true, 0, 0), (false, 1, 0), (true, 1, 0), (false, 2, 0), (true, 2, 0), (true, 2, 12), (false, 2, 12)])
    func leTextedUnCollegueNeDisparaitJamaisSansUnMot(_ c: (protocole: Bool, quand: Int, autres: Int)) async throws {
        let srv = FauxServeur(); srv.membres = ["l1"]
        let x = try await Appareil(srv), y = try await Appareil(srv)
        await x.s.passer(); await y.s.passer()
        func ecrire(_ d: Appareil, _ id: String, _ t: String) async throws {
            try await Task.sleep(for: .milliseconds(3))   // horloge : deux dates différentes
            let m = Date.now.timeIntervalSince1970 * 1000
            if var p = d.b.protocole(id) { p.commun.titre = t; p.commun.modifieLe = m; d.b.enregistrer(p) }
            if var a = d.b.aide(id) { a.commun.titre = t; a.commun.modifieLe = m; d.b.enregistrer(a) }
        }
        var id = ""
        if c.protocole { var p = Protocole.vierge(); p.commun.titre = "base"; p.commun.bibliotheque = "l1"; id = p.id; x.b.enregistrer(p) }
        else { var a = Aide.vierge(); a.commun.titre = "base"; a.commun.bibliotheque = "l1"; id = a.id; x.b.enregistrer(a) }
        // A2115 : d'autres modifications partent avec elle (un retour de plusieurs jours hors ligne).
        var autres: [String] = []
        for _ in 0..<c.autres {
            if c.protocole { var p = Protocole.vierge(); p.commun.titre = "autre"; p.commun.bibliotheque = "l1"; autres.append(p.id); x.b.enregistrer(p) }
            else { var a = Aide.vierge(); a.commun.titre = "autre"; a.commun.bibliotheque = "l1"; autres.append(a.id); x.b.enregistrer(a) }
        }
        await x.s.passer(); await y.s.passer()
        #expect(y.b.element(id)?.commun.titre == "base")
        await x.s.passer()   // un curseur : la liste entière se lit désormais
        let i = id
        try await ecrire(y, id, "collègue")
        for a in autres { try await ecrire(x, a, "autre 2") }
        if c.quand > 0 {
            try await ecrire(x, id, "moi")
            srv.sous { srv.apresMotif = (c.protocole ? "protocols" : "cognitive_aids") + "?select=id,updated_at,deleted_at,library_id&" + (c.quand == 1 ? "order=id.asc" : "id=in.")
                srv.apresListe = { srv.sous { srv.apresListe = nil }; await y.s.passer() } }
        } else {
            await y.s.passer()
            try await ecrire(x, id, "moi")
        }
        await x.s.passer()
        #expect(x.b.element(i)?.commun.titre == "moi")
        #expect(x.b.versions(de: i).contains { $0.donnees["title"].chaine == "collègue" }, "la version du collègue a disparu")
        #expect(x.s.conflits == ["moi"], "non dit : \(x.s.conflits)")
        await x.s.passer(); await y.s.passer()
        #expect(y.b.element(i)?.commun.titre == "moi" && x.s.conflits.count == 1)
        #expect(y.b.aEnvoyer.isEmpty && x.b.aEnvoyer.isEmpty)
        #expect(autres.allSatisfy { y.b.element($0)?.commun.titre == "autre 2" })
    }

    /// A2116 (perte vue au Mac, 6 sur 6) : l'envoi sous condition échoue sans réponse nette ; le second partait sans condition.
    @Test(arguments: [(FauxServeur.Panne.perdue, false), (.coupee, false), (.erreur500, false), (.perdue, true), (.coupee, true), (.erreur500, true)])
    func unEnvoiRateNEcrasePersonne(_ c: (panne: FauxServeur.Panne, collegue: Bool)) async throws {
        for protocole in [true, false] {
            let srv = FauxServeur(); srv.membres = ["l1"]
            let x = try await Appareil(srv), y = try await Appareil(srv)
            func ecrire(_ d: Appareil, _ id: String, _ t: String) async throws {
                try await Task.sleep(for: .milliseconds(3))   // horloge : deux dates différentes
                let m = Date.now.timeIntervalSince1970 * 1000
                if var p = d.b.protocole(id) { p.commun.titre = t; p.commun.modifieLe = m; d.b.enregistrer(p) }
                if var a = d.b.aide(id) { a.commun.titre = t; a.commun.modifieLe = m; d.b.enregistrer(a) }
            }
            let id: String
            if protocole { var p = Protocole.vierge(); p.commun.titre = "base"; p.commun.bibliotheque = "l1"; id = p.id; x.b.enregistrer(p) }
            else { var a = Aide.vierge(); a.commun.titre = "base"; a.commun.bibliotheque = "l1"; id = a.id; x.b.enregistrer(a) }
            await x.s.passer(); await y.s.passer(); await x.s.passer(); await y.s.passer()
            if c.collegue { try await ecrire(y, id, "collègue") }
            try await ecrire(x, id, "moi")
            srv.sous { srv.pannePATCH = c.panne; if c.collegue { srv.apresPanne = { await y.s.passer() } } }
            await x.s.passer(); await y.s.passer(); await x.s.passer()
            let titres = { (d: Appareil) in d.b.versions(de: id).compactMap { $0.donnees["title"].chaine } }
            #expect(srv.tables[protocole ? "protocols" : "cognitive_aids"]?[id]?["data"]["title"].chaine == "moi")
            #expect(x.b.element(id)?.commun.titre == "moi" && y.b.element(id)?.commun.titre == "moi")
            #expect(x.b.aEnvoyer.isEmpty && y.b.aEnvoyer.isEmpty)
            if c.collegue {
                #expect((titres(x) + titres(y)).contains("collègue"), "\(c.panne) : le texte du collègue a disparu")
                #expect(x.s.conflits.count + y.s.conflits.count == 1, "non dit, ou dit deux fois : \(x.s.conflits) \(y.s.conflits)")
            } else {
                #expect(x.s.conflits.isEmpty && titres(x).isEmpty, "fausse alerte ou copie de trop : \(x.s.conflits) \(titres(x))")
            }
        }
    }

    /// Nos propres envois ne passent jamais pour ceux d'un collègue : réponse perdue, puis date corrigée par le serveur
    /// (horloge de l'appareil en avance).
    @Test func sesPropresEnvoisNeSontPasUnConflit() async throws {
        let srv = FauxServeur(), x = try await Appareil(srv)
        await x.s.passer()
        var p = Protocole.vierge(); p.commun.titre = "un"; x.b.enregistrer(p); p = x.b.protocole(p.id)!
        func ecrire(_ t: String, _ m: Double) { var q = x.b.protocole(p.id)!; q.commun.titre = t; q.commun.modifieLe = m; x.b.enregistrer(q) }
        await x.s.passer()
        ecrire("deux", p.commun.modifieLe + 10)
        srv.sous { srv.postPerdu = true }
        await x.s.passer(); srv.sous { srv.horsLigne = false }
        #expect(x.s.conflits.isEmpty, "réponse perdue")
        ecrire("trois", p.commun.modifieLe + 20); await x.s.passer()
        #expect(x.s.conflits.isEmpty, "après la réponse perdue")
        srv.sous { srv.maintenant = p.commun.modifieLe + 500 }
        ecrire("quatre", p.commun.modifieLe + 90_000); await x.s.passer()
        ecrire("cinq", p.commun.modifieLe + 95_000); await x.s.passer()
        #expect(x.s.conflits.isEmpty && x.b.versions(de: p.id).isEmpty, "\(x.s.conflits)")
        #expect(srv.tables["protocols"]?[p.id]?["data"]["title"].chaine == "cinq")
    }

    @Test func deuxNotesEcritesHorsLigneSeGardent() async throws {
        let srv = FauxServeur()
        let a = try await Appareil(srv), b = try await Appareil(srv)
        var x = Aide.vierge(); x.commun.titre = "ACR"; a.b.enregistrer(x)
        for d in [a, b, a, b] { await d.s.passer() }
        b.b.ecrireNote(x.id, "Ampoules au tiroir 3")
        try await Task.sleep(for: .milliseconds(3))
        a.b.ecrireNote(x.id, "Code du coffre changé")
        for d in [a, b, a, b, a, b] { await d.s.passer() }
        for d in [a, b] {
            let n = d.b.notePerso(x.id)
            #expect(n.contains("tiroir 3") && n.contains("coffre changé"), "« \(n) »")
        }
        #expect(a.b.notePerso(x.id) == b.b.notePerso(x.id))
        #expect(a.b.notesAEnvoyer.isEmpty && b.b.notesAEnvoyer.isEmpty)
    }
}
