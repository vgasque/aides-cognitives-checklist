import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import Testing
@testable import AidesCompte

/// Le VRAI transport, devant un serveur local (port 8766, `Cache-Control: max-age=3600` comme le stockage de Supabase ; `SONDE_HTTP=1`) : rien de
/// ce qui passe ne reste dans le cache du système, où une copie des aides et du jeton survivrait à la déconnexion (A2084).
@Suite("Transport réel") struct SondesTransport {
    @Test(.enabled(if: ProcessInfo.processInfo.environment["SONDE_HTTP"] != nil))
    func rienNeResteDansLeCacheDuSysteme() async throws {
        let s = Serveur(url: URL(string: "http://localhost:8766")!, cle: "k")
        let avant = URLCache.shared.currentDiskUsage + URLCache.shared.currentMemoryUsage
        let r = try await TransportURLSession().envoyer(Requete(methode: "GET", chemin: "/a", entetes: ["Authorization": "Bearer SECRET"]), a: s)
        #expect(r.statut == 200 && !r.corps.isEmpty)
        let r2 = try await TransportURLSession().envoyer(Requete(methode: "GET", chemin: "/a"), a: s)
        #expect(r2.corps != r.corps, "la seconde lecture vient du cache, pas du serveur")
        try await Task.sleep(for: .milliseconds(500))
        let q = URLRequest(url: URL(string: "http://localhost:8766/a")!)
        #expect(URLCache.shared.cachedResponse(for: q) == nil)
        #expect(URLCache.shared.currentDiskUsage + URLCache.shared.currentMemoryUsage == avant)
    }
    /// Un serveur injoignable, une mauvaise adresse : une erreur sans statut (hors ligne), jamais une réponse.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["SONDE_HTTP"] != nil))
    func injoignableEstSansStatut() async throws {
        let s = Serveur(url: URL(string: "http://localhost:9")!, cle: "k")
        await #expect { _ = try await TransportURLSession().envoyer(Requete(methode: "GET", chemin: "/x"), a: s) } throws: { ($0 as? ErreurServeur)?.statut == nil }
    }
}
