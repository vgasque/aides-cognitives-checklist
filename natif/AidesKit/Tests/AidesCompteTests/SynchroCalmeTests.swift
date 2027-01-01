import Foundation
import Observation
import Testing
@testable import AidesModele
@testable import AidesBibliotheque
@testable import AidesCompte

/// A2147 : un passage sans rien de neuf ne réveille aucune vue et n'écrit rien.
@Suite("Synchro · calme (A2147)") @MainActor struct SynchroCalmeTests {
    private final class Compteur: @unchecked Sendable { var n = 0 }
    private func garnir(_ b: Bibliotheque, _ n: Int) {
        for k in 0..<n {
            var p = Protocole.vierge(); p.commun.titre = "Protocole \(k)"
            p.texte = String(repeating: "## Conduite\n- **Évaluer** le terrain\n- Prévenir l’équipe\n\n", count: 40)
            b.enregistrer(p)
        }
    }
    private func lit(_ b: Bibliotheque) {
        _ = b.ecritDans("L1"); _ = b.nomBibliotheque("L1"); _ = b.partagees; _ = b.suivi.count; _ = b.protocoles.count; _ = b.aides.count
        _ = b.categories.count; _ = b.epingles; _ = b.collections; _ = b.reprendre; _ = b.notes.count; _ = b.theme; _ = b.protocoleCoupe("x")
    }

    @Test func unPassageSansRienDeNeufNeReveilleRien() async throws {
        let s = FauxServeur(), d = dossierNeuf(), b = Bibliotheque(dossier: d), k = Compte(transport: s, coffre: CoffreMemoire())
        try await k.verifierCode("v@exemple.fr", "12345678")
        s.membres = ["L1"]
        let y = Synchronisation(compte: k, bibliotheque: b)
        garnir(b, 12)
        await y.passer(); await y.passer(); await y.passer()
        #expect(y.etat == .ok)
        #expect(!b.partagees.isEmpty && b.partagees == b.envoi.partagees)
        let c = Compteur()
        withObservationTracking { lit(b) } onChange: { c.n += 1 }
        let f = d.appendingPathComponent("synchro.json")
        let avant = try FileManager.default.attributesOfItem(atPath: f.path)[.modificationDate] as? Date
        try await Task.sleep(for: .milliseconds(20))
        await y.passer()
        #expect(y.etat == .ok)
        #expect(c.n == 0, "une vue s’est réveillée pour rien")
        #expect(try FileManager.default.attributesOfItem(atPath: f.path)[.modificationDate] as? Date == avant, "synchro.json réécrit pour rien")
    }

    /// Ce que les vues lisent suit toujours l'état d'envoi.
    @Test func leRefletSuit() async throws {
        let b = Bibliotheque(dossier: dossierNeuf()), c = Compteur()
        withObservationTracking { _ = b.ecritDans("L1") } onChange: { c.n += 1 }
        b.poserBibliotheques([BibliothequePartagee(id: "L1", nom: "SMUR", role: .lecteur)])
        #expect(c.n == 1); #expect(!b.ecritDans("L1")); #expect(b.nomBibliotheque("L1") == "SMUR")
        withObservationTracking { _ = b.theme } onChange: { c.n += 1 }
        b.poserPreference("theme", "dark")
        #expect(c.n == 2); #expect(b.theme == "dark")
        withObservationTracking { _ = b.reflet } onChange: { c.n += 1 }
        b.noterCoupure("images", reste: 9)
        #expect(c.n == 3); #expect(b.reflet.coupureReste == 9)
    }

    /// Relancée, l'app a le bon rôle et les bonnes préférences avant toute synchro : le reflet naît du fichier relu.
    @Test func leRefletRevientALaRelance() async throws {
        let d = dossierNeuf(), b = Bibliotheque(dossier: d)
        b.poserBibliotheques([BibliothequePartagee(id: "L1", nom: "SMUR", role: .editeur), BibliothequePartagee(id: "L2", nom: "SAMU", role: .lecteur)])
        b.poserPreference("theme", "dark")
        let r = Bibliotheque(dossier: d)
        #expect(r.partagees == b.partagees && r.partagees.count == 2)
        #expect(r.ecritDans("L1")); #expect(!r.ecritDans("L2")); #expect(r.theme == "dark"); #expect(r.reflet == b.reflet)
    }

    /// Le calendrier calculé rend ce que rendait le `DateFormatter`.
    @Test func lesDatesSontLesMemes() {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.timeZone = TimeZone(identifier: "UTC"); f.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        var ecarts = 0
        for s in stride(from: -5_000_000_000.0, through: 9_000_000_000, by: 7_654_321) {
            let t = f.string(from: Date(timeIntervalSince1970: s))
            if Horodatage.iso(s * 1000 + 7) != t + ".007Z" || Horodatage.ms(t + "Z") != s * 1000 { ecarts += 1 }
        }
        #expect(ecarts == 0)
        #expect(Horodatage.iso(951_782_400_000) == "2000-02-29T00:00:00.000Z")
        #expect(Horodatage.ms("2026-12-28T13:05:00.123456+00:00") == Horodatage.ms("2026-12-28T13:05:00.123Z"))
        #expect(Horodatage.ms("2026-12-28 15:05:00+02") == Horodatage.ms("2026-12-28T13:05:00Z"))
        #expect(Horodatage.ms("2026-12-28T07:35:00.5-05:30") == Horodatage.ms("2026-12-28T13:05:00.500Z"))
        for x in ["", "2026-02-30T00:00:00Z", "2026-13-01T00:00:00Z", "2026-12-28T13:05", "bonjour tout le monde", "2026-12-28T25:00:00Z", "2026-12-28T13:05:00x"] { #expect(Horodatage.ms(x) == nil) }
        _ = Horodatage.iso(.nan); _ = Horodatage.iso(.infinity); _ = Horodatage.iso(-1e300)
    }

    /// Le temps d'un passage sans rien de neuf, à 160 protocoles ; joué seulement avec `AIDES_VITESSE` (en « release »).
    @Test(.enabled(if: ProcessInfo.processInfo.environment["AIDES_VITESSE"] != nil)) func vitesse() async throws {
        let s = FauxServeur(), b = Bibliotheque(dossier: dossierNeuf()), k = Compte(transport: s, coffre: CoffreMemoire())
        try await k.verifierCode("v@exemple.fr", "12345678")
        s.membres = ["L1"]
        let y = Synchronisation(compte: k, bibliotheque: b)
        garnir(b, 160); await y.passer(); await y.passer()
        var t: [Double] = []
        for _ in 0..<9 { let a = ContinuousClock.now; await y.passer(); let z = ContinuousClock.now - a; t.append(Double(z.components.seconds) * 1000 + Double(z.components.attoseconds) / 1e15) }
        t.sort(); print("VITESSE passage sans rien de neuf : médiane \(String(format: "%.1f", t[4])) ms, max \(String(format: "%.1f", t[8])) ms")
    }
}
