#if targetEnvironment(simulator) || ESSAI_LINUX
import Foundation
import AidesCompte
#if ESSAI_LINUX
import Glibc
#endif

/// LE SERVEUR D'ESSAI (A2085) : `-essaiServeur http://127.0.0.1:8770` (essais d'interface) fait parler l'app au serveur
/// local d'`outils/serveur`, sous le vrai schéma. Simulateur seulement : ce fichier n'existe ni dans l'app d'un appareil,
/// ni dans celle du Mac, ni dans ce qui est publié — l'app ne peut pas y être détournée de son serveur.
enum ServeurEssai {
    static var adresse: Serveur? {
        guard let s = UserDefaults.standard.string(forKey: "essaiServeur"), let u = URL(string: s), u.host == "127.0.0.1" else { return nil }
        return Serveur(url: u, cle: "essai")
    }
}

/// La session de l'essai, dans sa racine à part : le trousseau du simulateur survit à l'app, un essai hériterait du
/// compte du précédent.
struct CoffreEssai: CoffreSession {
    let fichier: URL
    /// À côté de la racine, jamais dedans : à la connexion, `Espaces.preparer` déménage tout ce qu'elle contient.
    init(_ racine: URL) {
        fichier = racine.deletingLastPathComponent().appendingPathComponent("session-essai.json")
        if ProcessInfo.processInfo.arguments.contains("-essaiNeuf") { ecrire(nil) }
    }
    func lire() -> Data? { try? Data(contentsOf: fichier) }
    func ecrire(_ d: Data?) {
        guard let d else { try? FileManager.default.removeItem(at: fichier); return }
        try? FileManager.default.createDirectory(at: fichier.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? d.write(to: fichier, options: .atomic)
    }
}

/// Un HTTP/1.0 en clair vers cette machine seulement : `URLSession` refuse le clair (ATS), et l'autoriser dans
/// l'`Info.plist` l'autoriserait aussi dans l'app publiée.
struct TransportEssai: Transport {
    func envoyer(_ r: Requete, a serveur: Serveur) async throws -> Reponse {
        let port = UInt16(serveur.url.port ?? 80)
        return try await withCheckedThrowingContinuation { suite in
            DispatchQueue.global().async { suite.resume(with: Result { try Self.appel(r, port) }) }
        }
    }

    private static func appel(_ r: Requete, _ port: UInt16) throws -> Reponse {
        let panne = ErreurServeur(statut: nil, message: "serveur d’essai injoignable")
        #if ESSAI_LINUX
        let s = socket(AF_INET, Int32(SOCK_STREAM.rawValue), 0)
        #else
        let s = socket(AF_INET, SOCK_STREAM, 0)
        #endif
        guard s >= 0 else { throw panne }
        defer { close(s) }
        var delai = timeval(); delai.tv_sec = .init(r.delai)
        setsockopt(s, SOL_SOCKET, SO_RCVTIMEO, &delai, socklen_t(MemoryLayout<timeval>.size))
        var a = sockaddr_in()
        a.sin_family = sa_family_t(AF_INET)
        a.sin_port = port.bigEndian
        a.sin_addr.s_addr = UInt32(0x7F00_0001).bigEndian
        let ok = withUnsafePointer(to: &a) { p in
            p.withMemoryRebound(to: sockaddr.self, capacity: 1) { connect(s, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) }
        }
        guard ok == 0 else { throw panne }
        var tete = "\(r.methode) \(r.chemin) HTTP/1.0\r\nHost: 127.0.0.1\r\nContent-Length: \(r.corps?.count ?? 0)\r\n"
        for (k, v) in r.entetes { tete += "\(k): \(v)\r\n" }
        var envoi = [UInt8]((tete + "\r\n").utf8)
        if let c = r.corps { envoi += [UInt8](c) }
        var parti = 0
        while parti < envoi.count {
            let n = envoi[parti...].withUnsafeBytes { write(s, $0.baseAddress!, $0.count) }
            guard n > 0 else { throw panne }
            parti += n
        }
        var recu = Data(), bloc = [UInt8](repeating: 0, count: 65_536)
        while true {
            let n = read(s, &bloc, bloc.count)
            guard n >= 0 else { throw panne }
            if n == 0 { break }
            recu.append(contentsOf: bloc[0..<n])
        }
        guard let fin = recu.range(of: Data("\r\n\r\n".utf8)),
              let statut = String(decoding: recu[..<fin.lowerBound], as: UTF8.self).split(separator: " ").dropFirst().first.flatMap({ Int($0) })
        else { throw panne }
        return Reponse(statut: statut, corps: Data(recu[fin.upperBound...]))
    }
}
#endif
