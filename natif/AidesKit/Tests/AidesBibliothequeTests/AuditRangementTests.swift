import Foundation
import Testing
import AidesModele
import AidesMoteur
@testable import AidesBibliotheque

/// Défauts de l'audit du 31/12/2026, reproduits avant leur correction.
@Suite("Audit : rangement, dates, compte rendu") @MainActor struct AuditRangementTests {
    /// Un élément d'une bibliothèque ne prend jamais la catégorie d'une autre : celle du même nom chez lui, sinon rien ne
    /// change (`selCatPlan`, A483).
    @Test func rangerResteDansSaBibliotheque() throws {
        let b = Bibliotheque(dossier: FileManager.default.temporaryDirectory.appendingPathComponent("rang-" + UUID().uuidString))
        b.poserBibliotheques([BibliothequePartagee(id: "b1", nom: "Service", role: .editeur)])
        let perso = try #require(b.creerCategorie("Cardio"))
        let service = try #require(b.creerCategorie("cardio", bibliotheque: "b1"))
        let seule = try #require(b.creerCategorie("Trauma"))
        var x = Aide.vierge(); x.commun.titre = "Du service"; x.commun.bibliotheque = "b1"
        var y = Aide.vierge(); y.commun.titre = "À moi"
        b.enregistrer(x); b.enregistrer(y)
        b.ranger([x.id, y.id], dans: perso.id)
        #expect(b.aide(x.id)?.commun.categorie == service.id)
        #expect(b.aide(y.id)?.commun.categorie == perso.id)
        b.ranger([x.id, y.id], dans: seule.id)
        #expect(b.aide(x.id)?.commun.categorie == service.id, "Trauma n'existe pas dans Service")
        #expect(b.aide(y.id)?.commun.categorie == seule.id)
        b.ranger([x.id], dans: "")
        #expect(b.aide(x.id)?.commun.categorie == "")
    }

    /// Une date écrite « AAAA-MM-JJ » est grégorienne, même sur un appareil réglé sur un autre calendrier.
    @Test func datesGregoriennes() {
        var g = Calendar(identifier: .gregorian), th = Calendar(identifier: .buddhist)
        g.timeZone = TimeZone(identifier: "Europe/Paris")!; th.timeZone = g.timeZone
        let d = g.date(from: DateComponents(year: 2026, month: 12, day: 31, hour: 12))!
        #expect(Suivi.aujourdhui(d, calendrier: th) == "2026-12-31")
        #expect(Echange.jour(d, calendrier: th) == "2026-12-31")
        #expect(!Revision.aReverifier(valideLe: "2026-01", tousLes: 24, maintenant: d, calendrier: th))
        #expect(Revision.aReverifier(valideLe: "2024-01", tousLes: 24, maintenant: d, calendrier: th))
    }

    /// Un compteur ajouté en session puis retiré garde son nom dans le compte rendu, et le suivant ne prend pas un nom pris.
    @Test func compteurRetireGardeSonNom() throws {
        let acr = try #require(Exemples.aides().first { $0.commun.code == "ACR" })
        let t = Date(timeIntervalSince1970: 1_700_000_000)
        var s = Session(aide: acr, debut: t)
        let u0 = s.ajouterCompteur(aide: acr, t: t), un = try #require(u0)
        _ = s.ajouterCompteur(aide: acr, t: t)
        s.nommerAdHoc(un, "Culots", t: t)
        s.retirerAdHoc(un, t: t)
        _ = s.ajouterCompteur(aide: acr, t: t)
        let noms = s.adHoc.compteurs.map(\.libelle)
        #expect(Set(noms).count == noms.count)
        let r = CompteRendu(session: s, aide: acr.avec(s), maintenant: t.addingTimeInterval(60))
        #expect(r.chronologie.contains { $0.libelle == "Culots n° 1" })
    }
}
