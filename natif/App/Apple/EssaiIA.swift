#if targetEnvironment(simulator)
import Foundation
import AidesBibliotheque
import AidesCompte
import AidesModele

/// `-essaiIA` (essais et captures, simulateur seulement) : un compte INVENTÉ dont l'IA répond sur place. Aucune requête ne
/// quitte le simulateur, et ce que « l'IA » écrit ne dit rien de clinique. `-essaiIASansCle` : aucune clé encore branchée.
enum EssaiIA {
    private static func dit(_ a: String) -> Bool { ProcessInfo.processInfo.arguments.contains(a) }
    @MainActor static var compte: Compte? {
        guard dit("-essaiIA") || dit("-essaiIASansCle") else { return nil }
        return Compte(serveur: Serveur(url: URL(string: "http://127.0.0.1:9")!, cle: "essai"), transport: TransportIA(cle: !dit("-essaiIASansCle")), coffre: CoffreIA())
    }
    @MainActor static func poser(_ b: Bibliotheque) {
        guard dit("-essaiIA"), !b.ia.active else { return }
        b.reglerIA { $0.active = true; $0.poser(.normal) }
        b.choisirFacon(ia: true)
    }
}

private struct CoffreIA: CoffreSession {
    func lire() -> Data? {
        let j: JSON = ["access_token": "essai", "refresh_token": "essai", "expires_at": .number((Date.now.timeIntervalSince1970 + 86_400).rounded()), "user": ["id": "essai-ia", "email": "essai@example.org"]]
        return j.ecrire()
    }
    func ecrire(_ d: Data?) {}
}

/// La fonction `ia` et `ia_me`, jouées ici ; tout le reste (la synchro) échoue comme hors connexion.
private actor TransportIA: Transport {
    private var cle: Bool, modele: String
    init(cle: Bool) { self.cle = cle; modele = cle ? "claude-exemple" : "" }

    func envoyer(_ r: Requete, a serveur: Serveur) async throws -> Reponse {
        let c = r.corps.flatMap { JSON.lire($0) } ?? .null
        func ok(_ j: JSON) -> Reponse { Reponse(statut: 200, corps: j.ecrire()) }
        if r.chemin.hasSuffix("/rpc/ia_me") {
            let k: JSON = ["provider": "claude", "model": .string(modele), "hint": "9f3K", "active": .bool(!modele.isEmpty)]
            let f = Date.ISO8601FormatStyle(timeZone: TimeZone(identifier: "UTC")!).year().month().day()
            let jours: [JSON] = [3, 1, 0, 4, 2, 5, 4].enumerated().map { i, n in
                ["d": .string(Date.now.addingTimeInterval(Double(i - 6) * 86_400).formatted(f)), "n": .number(Double(n)), "ti": .number(Double(n) * 2_900), "tw": .number(Double(n) * 640)]
            }
            return ok(["ok": .bool(true), "used": 4, "auto": 2, "keys": .array(cle ? [k] : []), "sert": cle ? k : .null, "days": .array(cle ? jours : [])])
        }
        if r.chemin.hasSuffix("/rpc/ia_use") { modele = c["p_model"].chaine ?? ""; return ok(.bool(true)) }
        if r.chemin.hasSuffix("/rpc/ia_forget") { cle = false; modele = ""; return ok(.bool(true)) }
        guard r.chemin.hasSuffix("/functions/v1/ia") else { throw ErreurServeur(statut: nil, message: "essai : hors connexion") }
        switch c["a"].chaine {
        case "key": cle = true; return ok(["ok": .bool(true), "models": ["claude-exemple", "claude-exemple-2"]])
        case "models": return ok(["ok": .bool(true), "models": ["claude-exemple", "claude-exemple-2"]])
        default:
            try await Task.sleep(for: .milliseconds(900))
            let t = reponse(c["task"].chaine ?? "", c["prompt"].chaine ?? "")
            return ok(["ok": .bool(true), "text": .string(t), "abs": "Résumé d’exemple, sans contenu clinique. Une phrase d’exemple de la parution.", "n": 5, "a": 2])
        }
    }

    /// Des extraits du texte envoyé, pour que les contrôles de l'app passent comme avec une vraie réponse.
    private func reponse(_ tache: String, _ p: String) -> String {
        let L = p.components(separatedBy: "\n").map { $0.trimmingCharacters(in: CharacterSet(charactersIn: " -•*\t")) }
            .filter { $0.count > 14 && $0.count < 140 && !$0.contains("{") && !$0.contains("\"") && !$0.contains("«") && $0.rangeOfCharacter(from: .decimalDigits) == nil }
        // Le texte de l'élément est en fin de demande.
        let X = Array(L.suffix(6)), un = X.first ?? "", deux = X.dropFirst().first ?? un, trois = X.dropFirst(2).first ?? un
        let situation = "Situation d’exemple, écrite pour l’essai de l’application. Elle tient en deux phrases et ne dit rien de clinique."
        let j: JSON = switch tache {
        case "cas" where p.contains("\"sujet\""): ["sujet": "Un sujet d’exemple", "situation": .string(situation), "question": "Que faites-vous en premier\u{a0}?",
                                                "attendus": ["Première ligne de la correction d’exemple", "Deuxième ligne de la correction d’exemple"], "cite": [.string(un), .string(deux), .string(trois)]]
        case "cas": ["situation": .string(situation), "question": "Que faites-vous en premier\u{a0}?", "cite": [.string(un), .string(deux), .string(trois)]]
        case "quiz": ["questions": [["q": "Première question d’exemple\u{a0}?", "cite": [.string(un)]], ["q": "Deuxième question d’exemple\u{a0}?", "cite": [.string(deux)]]]]
        case "relire": ["acquis": [.string(un)], "partiel": [], "manques": [.string(deux), .string(trois)], "ecarts": [], "hors": []]
        case "lire": ["niveau": "reco", "points": [["cite": .string(un), "effet": "nuance", "src": "Une phrase d’exemple de la parution.", "grade": "", "note": "Remarque d’exemple."]], "absents": ["Un point d’exemple que le texte ne traite pas"]]
        default: [:]
        }
        return String(decoding: j.ecrire(), as: UTF8.self)
    }
}
#endif
