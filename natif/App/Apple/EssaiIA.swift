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
        if dit("-essaiEcritures") { ecritures(b) }
    }
    /// `-essaiEcritures` : deux réponses déjà rendues, dans « À traiter », et une aide dont le protocole a changé (A2205).
    @MainActor private static func ecritures(_ b: Bibliotheque) {
        guard let p = b.protocoles.first(where: { $0.titre == "Ranger le chariot" }) else { return }
        let le = Date.now.timeIntervalSince1970 * 1000
        var x = EcritureIA(etat: .prete, genre: .aide, le: le, titre: "Aide d’exemple à jeter", fournisseur: .claude)
        x.texte = #"{"version":4,"fiches":[{"title":"Aide d’exemple à jeter","blocks":[{"id":"b1","kind":"do","title":"Bloc d’exemple","items":["Une étape d’exemple"],"next":null}]}]}"#
        x.source = p.texte; x.aSource = true; x.libelle = "«\u{a0}\(p.titre)\u{a0}»"; x.remarques = []
        b.poserEcriture(x)
        var y = EcritureIA(etat: .prete, genre: .protocole, le: le, titre: "Protocole d’exemple à relire", fournisseur: .claude)
        y.texte = "# Protocole d’exemple à relire\n\n## Avant\n\n- Une ligne d’exemple\n- Une autre, avec 999 mg d’un produit d’exemple"
        y.source = p.texte; y.aSource = true; y.libelle = x.libelle
        b.poserEcriture(y)
        var a = Aide.neuve(categorie: nil, bibliotheque: nil)
        a.commun.titre = "Aide à revoir"
        a.protocoleSource = ProtocoleSource(id: p.id, empreinte: "ancienne", date: Int(le) - 40 * 86_400_000)
        b.enregistrer(a)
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
    /// Une consigne « Échouer… » échoue une fois, d'une réponse trop longue.
    private var aEchoue = false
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
            let tache = c["task"].chaine ?? ""
            try await Task.sleep(for: .milliseconds(["aide", "proto"].contains(tache) ? 3_000 : 900))
            if tache == "aide", !aEchoue, c["prompt"].chaine?.contains("Échouer") == true { aEchoue = true; return Reponse(statut: 422, corps: (["ok": .bool(false), "err": "coupe"] as JSON).ecrire()) }
            let t = tache == "aide" || tache == "proto" || tache == "revue" ? ecriture(tache, c["prompt"].chaine ?? "", c["doc"]["t"].chaine ?? "") : reponse(tache, c["prompt"].chaine ?? "")
            return ok(["ok": .bool(true), "text": .string(t), "abs": "Résumé d’exemple, sans contenu clinique. Une phrase d’exemple de la parution.", "n": 5, "a": 2])
        }
    }

    /// « Avec votre IA » (A2205) : une question d'abord, puis une aide inventée qui porte une valeur absente des sources.
    private func ecriture(_ tache: String, _ p: String, _ source: String) -> String {
        let cite = source.components(separatedBy: "\n").map { $0.trimmingCharacters(in: CharacterSet(charactersIn: " -•*#\t")) }.first { $0.count > 14 && $0.count < 140 } ?? ""
        let j: JSON
        switch tache {
        case "proto": return "# Protocole d’exemple\n\n## Avant\n- Une première ligne d’exemple\n- Une deuxième, avec 999 mg d’un produit d’exemple\n\n## Après\nUne phrase d’exemple, sans contenu clinique."
        case "revue": j = ["remarques": [["type": "manque", "cite": .string(cite), "texte": "Une remarque d’exemple\u{a0}: cette ligne de la source n’est pas dans l’aide."]]]
        case _ where !p.contains("=== NOS ÉCHANGES"):
            j = ["questions": [["q": "Première question d’exemple\u{a0}?", "propose": "Une réponse proposée par l’exemple"], ["q": "Deuxième question d’exemple\u{a0}?", "propose": "Une autre réponse proposée"]]]
        default:
            j = ["version": 4, "fiches": [["title": "Aide d’exemple écrite par l’IA", "blocks": [
                    ["id": "b1", "kind": "do", "title": "Premier bloc d’exemple", "items": [.string(cite), "Une étape d’exemple", "Préparer 999 mg d’un produit d’exemple"], "next": "b2"],
                    ["id": "b2", "kind": "do", "title": "Deuxième bloc d’exemple", "items": ["Une dernière étape d’exemple"], "next": .null]]]],
                 "doutes": [["type": "Portée", "texte": "Un doute d’exemple\u{a0}: la source ne dit pas pour qui.", "cite": .string(cite)]]]
        }
        return String(decoding: j.ecrire(), as: UTF8.self)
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
