import Foundation
import Testing
import AidesModele
import AidesMoteur
import AidesBibliotheque
@testable import AidesCompte

/// Un transport qui exécute un geste PENDANT l'aller-retour de `share_pull` (la main n'attend pas le réseau).
final class RelaisLent: Transport, @unchecked Sendable {
    let vrai: FauxRelais
    var pendant: (@MainActor () -> Void)?
    init(_ v: FauxRelais) { vrai = v }
    func envoyer(_ r: Requete, a s: Serveur) async throws -> Reponse {
        let rep = try await vrai.envoyer(r, a: s)
        if r.chemin.hasSuffix("share_pull"), let g = pendant { pendant = nil; await g() }
        return rep
    }
}

@Suite("Sondes · partage") @MainActor struct SondesPartage {
    /// L'invité coche une étape pendant l'aller-retour du geste d'avant : sa coche ne doit pas disparaître.
    @Test func unGesteDeLInvitePendantLAllerRetourTient() async throws {
        let srv = FauxRelais(), lent = RelaisLent(srv)
        let bh = Bibliotheque(dossier: dossierNeuf()), bi = Bibliotheque(dossier: dossierNeuf())
        let acr = try #require(bh.aides.first { $0.commun.code == "ACR" })
        _ = bh.demarrer(acr)
        let hote = Relais(compte: Compte(transport: srv, coffre: CoffreMemoire()))
        let invite = Relais(compte: Compte(transport: lent, coffre: CoffreMemoire()))
        try await hote.heberger(session: bh.session(pour: acr)!, aide: acr.json)
        try await invite.rejoindre(code: hote.code!, role: "IDE")
        let recue = Migration.aide(try #require(invite.fiche))
        bi.enregistrer(recue); _ = bi.demarrer(recue)
        await hote.tour(bh); await invite.tour(bi)
        bi.modifier(recue) { _ = $0.basculer(0, aide: recue, t: .now) }
        lent.pendant = { bi.modifier(recue) { _ = $0.basculer(1, aide: recue, t: .now) } }
        await invite.tour(bi)
        #expect(bi.session(pour: recue)?.coches.count == 2, "la 2e coche de l'invité a disparu de son écran")
        await invite.tour(bi); await hote.tour(bh)
        #expect(bh.session(pour: acr)?.coches.count == 2, "l'hôte ne l'a jamais reçue")
    }

    /// Le tout premier tour peut durer (réseau lent, 25 s au plus) : ce que l'invité coche pendant ce temps ne se perd pas,
    /// et rien de sa session neuve ne repousse celle de l'hôte.
    @Test func unGesteDeLInvitePendantLePremierTourPart() async throws {
        let srv = FauxRelais(), lent = RelaisLent(srv)
        let bh = Bibliotheque(dossier: dossierNeuf()), bi = Bibliotheque(dossier: dossierNeuf())
        let acr = try #require(bh.aides.first { $0.commun.code == "ACR" })
        _ = bh.demarrer(acr)
        bh.modifier(acr) { _ = $0.basculer(0, aide: acr, t: .now) }
        let hote = Relais(compte: Compte(transport: srv, coffre: CoffreMemoire()))
        let invite = Relais(compte: Compte(transport: lent, coffre: CoffreMemoire()))
        try await hote.heberger(session: bh.session(pour: acr)!, aide: acr.json)
        await hote.tour(bh)
        try await invite.rejoindre(code: hote.code!, role: "IDE")
        let recue = Migration.aide(try #require(invite.fiche))
        bi.enregistrer(recue); _ = bi.demarrer(recue)
        lent.pendant = { bi.modifier(recue) { _ = $0.basculer(1, aide: recue, t: .now) } }
        await invite.tour(bi)
        #expect(bi.session(pour: recue)?.coches.count == 2, "l'écran de l'invité a perdu un geste")
        let avant = srv.evs.count
        await invite.tour(bi); await hote.tour(bh)
        #expect(bh.session(pour: acr)?.coches.count == 2, "l'hôte ne l'a jamais reçu")
        #expect(srv.evs.count - avant <= 1, "l'invité a renvoyé autre chose que son geste")
    }

    /// Le réseau tombe juste après avoir rejoint : ce que l'invité coche avant le premier tour réussi ne se perd pas.
    @Test func lesGestesDeLInviteAvantLePremierTourPartent() async throws {
        let srv = FauxRelais(), sien = FauxRelaisCoupe(srv)
        let bh = Bibliotheque(dossier: dossierNeuf()), bi = Bibliotheque(dossier: dossierNeuf())
        let acr = try #require(bh.aides.first { $0.commun.code == "ACR" })
        _ = bh.demarrer(acr)
        bh.modifier(acr) { _ = $0.basculer(0, aide: acr, t: .now) }
        let hote = Relais(compte: Compte(transport: srv, coffre: CoffreMemoire()))
        let invite = Relais(compte: Compte(transport: sien, coffre: CoffreMemoire()))
        try await hote.heberger(session: bh.session(pour: acr)!, aide: acr.json)
        try await invite.rejoindre(code: hote.code!, role: "IDE")
        let recue = Migration.aide(try #require(invite.fiche))
        bi.enregistrer(recue); _ = bi.demarrer(recue)
        sien.coupe = true
        await invite.tour(bi)
        bi.modifier(recue) { _ = $0.basculer(1, aide: recue, t: .now) }
        await invite.tour(bi)
        sien.coupe = false
        await hote.tour(bh)
        await invite.tour(bi)
        #expect(bi.session(pour: recue)?.coches.count == 2, "l'écran de l'invité a perdu un geste")
        await invite.tour(bi); await hote.tour(bh)
        #expect(bh.session(pour: acr)?.coches.count == 2, "l'hôte ne l'a jamais reçu")
    }
}

/// Le réseau d'un seul appareil : l'autre garde le sien.
final class FauxRelaisCoupe: Transport, @unchecked Sendable {
    let vrai: FauxRelais
    var coupe = false
    init(_ v: FauxRelais) { vrai = v }
    func envoyer(_ r: Requete, a s: Serveur) async throws -> Reponse {
        if coupe { throw ErreurServeur(statut: nil, message: "hors ligne") }
        return try await vrai.envoyer(r, a: s)
    }
}
