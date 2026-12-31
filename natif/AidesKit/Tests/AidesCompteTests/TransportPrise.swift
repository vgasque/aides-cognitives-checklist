// Sous Linux, `URLSession` tourne parfois à vide après une connexion coupée net (libdispatch, aucune ligne de l'app dans la
// pile) : les sondes du serveur d'essai passent par une prise. Sur le Mac, elles gardent `TransportURLSession`.
#if os(Linux)
import Foundation
import AidesModele
@testable import AidesCompte

struct TransportPrise: Transport {
    func envoyer(_ r: Requete, a serveur: Serveur) async throws -> Reponse {
        let port = UInt16(serveur.url.port ?? 80)
        return try await withCheckedThrowingContinuation { suite in
            DispatchQueue.global().async { suite.resume(with: Result { try Self.appel(r, port) }) }
        }
    }

    private static func appel(_ r: Requete, _ port: UInt16) throws -> Reponse {
        let panne = ErreurServeur(statut: nil, message: "serveur d’essai injoignable")
        let s = socket(AF_INET, Int32(SOCK_STREAM.rawValue), 0)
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
            let n = envoi[parti...].withUnsafeBytes { send(s, $0.baseAddress!, $0.count, Int32(MSG_NOSIGNAL)) }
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
typealias TransportSonde = TransportPrise
#else
@testable import AidesCompte
typealias TransportSonde = TransportURLSession
#endif
