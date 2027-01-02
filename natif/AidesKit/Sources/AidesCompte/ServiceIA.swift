import Foundation
import Observation
import AidesModele
import AidesBibliotheque

/// Une demande à l'IA branchée (`iaSend`) : ce qui part, et d'où.
public struct DemandeIA: Sendable {
    public struct Article: Sendable, Equatable {
        public var texte: String, nom: String, pdf: Data?
        public init(texte: String, nom: String, pdf: Data? = nil) { self.texte = texte; self.nom = nom; self.pdf = pdf }
    }
    public var tache: IA.Tache, prompt: String
    /// La bibliothèque de l'élément : le serveur refuse celle que son administrateur a fermée à l'IA (A899).
    public var bibliotheque: String?
    public var pmid: String?
    public var article: Article?
    /// La réservation (`IA.cleLecture`, `IA.cleCas`) ; nil : un geste voulu, qui refait ce qui existe.
    public var cle: String?
    public init(_ t: IA.Tache, prompt: String, bibliotheque: String? = nil, pmid: String? = nil, article: Article? = nil, cle: String? = nil) {
        self.cle = cle; tache = t; self.prompt = prompt; self.bibliotheque = bibliotheque; self.pmid = pmid; self.article = article
    }
}
public struct ReponseIA: Sendable, Equatable {
    public var texte: String
    /// Le résumé de PubMed que le serveur a joint : c'est sur lui que les phrases citées sont vérifiées.
    public var resume = ""
    public var pdf = false
}
/// Un refus, sous le code de la PWA ; son message s'écrit ici (`IA.message`), jamais par le serveur.
public struct RefusIA: Error, Sendable, Equatable {
    public var code: String, max = 0
    public init(_ c: String, max: Int = 0) { code = c; self.max = max }
}

/// L'IA BRANCHÉE (A2203), la même que dans la PWA : tout passe par la fonction `ia` du serveur, qui garde la clé chiffrée et
/// ne la rend jamais. Rien ne part sans compte, ni pendant une session (règle 11), ni d'une bibliothèque fermée à l'IA.
@MainActor @Observable
public final class ServiceIA {
    public enum Etat: Sendable { case inconnu, pret, pasInstallee, muet, refuse }
    public struct Jour: Sendable, Equatable { public var jour: String, n: Int, envoye: Double, recu: Double }
    public private(set) var etat = Etat.inconnu
    public private(set) var cles: [CleIA] = []
    public private(set) var regle: RegleIA?
    /// Les demandes du jour, tous appareils confondus.
    public private(set) var faites = 0
    /// Ses lectures d'office ; nil : un serveur qui ne les compte pas.
    public private(set) var office: Int?
    public private(set) var jours: [Jour]?
    public private(set) var litDOffice = false
    /// Posé par l'app.
    public var horsLigne = false
    /// Posé par l'app : l'état du compte relu et envoyé (`Synchronisation.releverEtat`, A2206).
    @ObservationIgnored public var relever: (@MainActor () async -> Bool)?
    /// Posé par l'app : les textes « À traiter » relus et envoyés (`Synchronisation.releverTextes`, A2207).
    @ObservationIgnored public var partagerTextes: (@MainActor () async -> Void)?

    @ObservationIgnored private let compte: Compte
    @ObservationIgnored private let bib: Bibliotheque
    @ObservationIgnored private let attendre: @Sendable (Int) async -> Void

    public init(_ c: Compte, _ b: Bibliotheque, attendre: @escaping @Sendable (Int) async -> Void = { try? await Task.sleep(for: .milliseconds($0)) }) {
        compte = c; bib = b; self.attendre = attendre
    }

    // MARK: - Ce qui sert

    /// `iaSrvOn` : un fournisseur ET un modèle, sur un compte connecté.
    public var branchee: Bool { compte.connecte && !(bib.ia.cle?.modele ?? "").isEmpty }
    public var fournisseur: IA.Fournisseur? { bib.ia.cle?.f }
    public var plafondAtteint: Bool { faites >= bib.ia.plafond }
    public var motsCle: String { bib.ia.cleEtablissement ? "la clé de votre établissement" : "votre clé" }
    /// `iaCan`, l'IA branchée et la bibliothèque ouverte.
    public func peut(_ t: IA.Tache, _ e: Element? = nil) -> Bool { peut(t, bibliotheque: e?.commun.bibliotheque) }
    private func peut(_ t: IA.Tache, bibliotheque l: String?) -> Bool {
        branchee && bib.ia.active && bib.ia.taches.contains(t) && bib.sessions.isEmpty && bib.bibliothequeOuverteIA(l)
    }

    /// `iaSrvSync` : ce que le serveur dit du compte. La règle de l'établissement range les réglages.
    @discardableResult public func relire() async -> Bool {
        guard compte.connecte else { etat = .inconnu; cles = []; regle = nil; jours = nil; office = nil; faites = 0; return false }
        let j: JSON
        do { j = try await compte.rpc("ia_me") ?? .null } catch { etat = (error as? ErreurServeur)?.statut == 404 ? .pasInstallee : .muet; return false }
        guard j["ok"] == .bool(true) else { etat = .refuse; return false }
        func num(_ v: JSON, _ m: Double = 9999) -> Double { let n = v.nombreJS ?? 0; return n.isFinite ? max(0, min(m, n.rounded(.down))) : 0 }
        cles = (j["keys"].tableau ?? []).prefix(8).compactMap(CleIA.lue)
        faites = Int(num(j["used"]))
        office = j["auto"].estNul ? nil : Int(num(j["auto"]))
        jours = j["days"].tableau.map { $0.suffix(7).compactMap { d in
            guard let s = d["d"].chaine, s.utf8.count == 10 else { return nil }
            return Jour(jour: s, n: Int(num(d["n"])), envoye: num(d["ti"], 1e12), recu: num(d["tw"], 1e12))
        } }
        regle = RegleIA.lue(j["etab"])
        etat = .pret
        // Ce qui sert est dit par le serveur ; un serveur d'avant ne le dit pas : c'est la clé active du compte.
        var cle = cles.first(where: \.active), etab = false
        if j.objet?["sert"] != nil {
            cle = CleIA.lue(j["sert"])
            etab = cle != nil && j["sert"]["src"].chaine == "etab"
            if let f = cle?.f { cle?.fin = etab ? "" : cles.first { $0.f == f }?.fin ?? "" }
        }
        cle?.active = false
        bib.reglerIA { $0.cle = cle; $0.cleEtablissement = etab; $0.borner(regle) }
        return true
    }

    // MARK: - L'appel (`iaSrvCall`)

    private func appeler(_ corps: [String: JSON], delai: TimeInterval = 150, rejeu: Bool = false) async -> Result<JSON, RefusIA> {
        await compte.frais()
        let r: Reponse
        do {
            r = try await compte.transport.envoyer(Requete(methode: "POST", chemin: "/functions/v1/ia", corps: JSON.object(corps).ecrire(),
                                                           entetes: compte.entetes(), delai: delai), a: compte.serveur)
        } catch { return .failure(RefusIA(Task.isCancelled ? "annule" : (error as? ErreurServeur)?.horsDelai == true ? "delai" : "reseau")) }
        if Task.isCancelled { return .failure(RefusIA("annule")) }
        if r.statut == 401, !rejeu, compte.connecte, await compte.rafraichir() { return await appeler(corps, delai: delai, rejeu: true) }
        let j = r.json ?? .null
        if let n = j["n"].nombre, n.isFinite { faites = Int(max(0, min(9999, n))) }
        if let a = j["a"].nombre, a.isFinite { office = Int(max(0, min(9999, a))) }
        if j["ok"] == .bool(true) { return .success(j) }
        return .failure(RefusIA(j["err"].chaine ?? (r.statut == 404 ? "config" : "reseau"), max: Int(max(0, min(9999, j["max"].nombre ?? 0)))))
    }

    /// Une demande, une réponse. La demande porte le fournisseur et le modèle AFFICHÉS : si un autre appareil les a changés,
    /// le serveur refuse avant tout envoi (`change`, A874).
    public func demander(_ d: DemandeIA, office: Int? = nil) async -> Result<ReponseIA, RefusIA> {
        guard bib.sessions.isEmpty else { return .failure(RefusIA("refuse")) }
        if etat == .inconnu { await relire() }
        guard let c = bib.ia.cle, branchee else { return .failure(RefusIA("modele")) }
        if !bib.bibliothequeOuverteIA(d.bibliotheque) { return .failure(RefusIA("bibliotheque")) }
        if plafondAtteint { await relire(); if plafondAtteint { return .failure(RefusIA("plafond", max: bib.ia.plafond)) } }
        if Task.isCancelled { return .failure(RefusIA("annule")) }
        var b: [String: JSON] = ["a": "ask", "task": .string(d.tache.rawValue), "prompt": .string(d.prompt), "provider": .string(c.f.rawValue),
                                 "model": .string(c.modele), "cap": .number(Double(bib.ia.plafond))]
        if let p = d.pmid { b["pmid"] = .string(p) }
        if let l = d.bibliotheque { b["lib"] = .string(l) }
        if let office { b["auto"] = .number(Double(office)) }
        if let c = d.cle { b["cle"] = .string(c) }   // un serveur d’avant l’ignore
        var pdf = false
        if let a = d.article {
            var o: [String: JSON] = ["t": .string(a.texte)]
            if let p = a.pdf, c.f.litPDF { o["pdf"] = .string(p.base64EncodedString()); pdf = true }
            b["doc"] = .object(o)
        }
        switch await appeler(b, delai: pdf ? 300 : 150) {
        case .failure(let e):
            if ["change", "cle", "modele"].contains(e.code) { await relire() }
            return .failure(e)
        case .success(let j):
            guard let t = j["text"].chaine else { return .failure(RefusIA("forme")) }
            let abs = Apprendre.prefixe(j["abs"].chaine ?? "", 12000)
            if d.article != nil && j["art"] != .bool(true) { return .failure(RefusIA("art")) }   // un serveur d'avant lirait le résumé, en silence
            if d.tache == .lire && d.article == nil && d.pmid != nil && Apprendre.trim(abs).isEmpty { return .failure(RefusIA("resume")) }
            return .success(ReponseIA(texte: t, resume: abs, pdf: pdf && j["pdf"] == .bool(true)))
        }
    }

    // MARK: - Écrire (A1282, A1300 ; A2205)

    /// L'IA branchée peut écrire ici (`iaSrvOn`) ; une bibliothèque fermée à l'IA ne donne ni ne reçoit rien.
    public var peutEcrire: Bool { branchee && bib.ia.active && bib.sessions.isEmpty }
    /// Une demande d'écriture ou de relecture (`aide`, `proto`, `revue`) : ses sources à côté, et le temps qu'il faut. Le
    /// serveur répond d'abord des espaces, un toutes les 15 s, puis l'élément : l'attente entière est bornée ici.
    func ecrire(_ tache: String, prompt: String, doc: EcrireIA.Envoi, bibliotheque: String?, cle: String? = nil) async -> Result<String, RefusIA> {
        guard let c = bib.ia.cle, branchee else { return .failure(RefusIA("modele")) }
        if !bib.bibliothequeOuverteIA(bibliotheque) { return .failure(RefusIA("bibliotheque")) }
        var b: [String: JSON] = ["a": "ask", "task": .string(tache), "prompt": .string(prompt), "provider": .string(c.f.rawValue),
                                 "model": .string(c.modele), "cap": .number(Double(bib.ia.plafond)), "doc": doc.json]
        if let l = bibliotheque { b["lib"] = .string(l) }
        if let cle { b["cle"] = .string(cle) }
        let corps = b
        let r = await withTaskGroup(of: Result<JSON, RefusIA>.self) { g in
            g.addTask { await self.appeler(corps, delai: Self.longue) }
            g.addTask { try? await Task.sleep(for: .seconds(Self.longue)); return .failure(RefusIA(Task.isCancelled ? "annule" : "delai")) }
            let r = await g.next()!
            g.cancelAll()
            return r
        }
        if case .failure(let e) = r, ["change", "cle", "modele"].contains(e.code) { await relire() }
        return r.flatMap { j in j["text"].chaine.map(Result.success) ?? .failure(RefusIA("reseau")) }
    }
    nonisolated static let longue = 400.0

    // MARK: - La clé (A873)

    private func modeles(_ j: JSON) -> [String] { Array((j["models"].tableau ?? []).map(CleIA.nomDeModele).filter { !$0.isEmpty }.prefix(80)) }
    public func modeles(_ f: IA.Fournisseur) async -> Result<[String], RefusIA> {
        await appeler(["a": "models", "provider": .string(f.rawValue)]).map(modeles)
    }
    /// `^[\x21-\x7e]{16,300}$`.
    public static func cleValide(_ s: String) -> Bool { (16...300).contains(s.utf8.count) && s.utf8.allSatisfy { (0x21...0x7E).contains($0) } }
    /// Le serveur fait vérifier la clé par le fournisseur, puis la garde chiffrée. Elle n'est gardée nulle part ici.
    public func brancher(_ f: IA.Fournisseur, cle: String) async -> Result<[String], RefusIA> {
        let r = await appeler(["a": "key", "provider": .string(f.rawValue), "key": .string(cle)]).map(modeles)
        if case .success = r { await relire() }
        return r
    }
    public func choisir(_ f: IA.Fournisseur, modele: String) async -> Bool { await regler("ia_use", ["p_provider": .string(f.rawValue), "p_model": .string(modele)]) }
    public func retirer(_ f: IA.Fournisseur) async -> Bool { await regler("ia_forget", ["p_provider": .string(f.rawValue)]) }
    private func regler(_ nom: String, _ c: JSON) async -> Bool {
        let ok = (try? await compte.rpc(nom, c)) != nil
        await relire()
        return ok
    }

    // MARK: - La lecture d'office (A893, A894)

    public var officePermise: Bool {
        bib.ia.office && peut(.lire) && bib.veille.active && !bib.veille.enPause(Suivi.aujourdhui())
    }
    /// `iaAutoFait` : le plus grand des deux comptes, celui du serveur et celui de cet appareil.
    public var officeFaites: Int { max(office ?? 0, bib.ia.officeJour == Suivi.aujourdhui() ? bib.ia.officeFaites : 0) }
    /// `iaAutoFile` : à lire, de PubMed, rapprochée d'un élément, d'un type qui le vaut, jamais déjà lue d'office.
    public var aLireDOffice: [(l: CalculVeille.Ligne, e: Element)] {
        bib.calculVeille.liste(.lire).compactMap { l in
            guard l.id.hasPrefix("pm:"), [.reco, .meta, .essai].contains(l.p.rang), bib.veille.marques[l.id]?.lueParIA == nil,
                  let e = l.els.lazy.compactMap({ self.bib.element($0.id) }).first(where: bib.iaLit) else { return nil }
            return (l, e)
        }
    }
    /// Une à une ; un refus, une panne, un plafond : la série s'arrête, rien n'est retenté. Elle ne marque rien « lu ».
    public func lireDOffice() async {
        guard !litDOffice, officePermise, !horsLigne, !aLireDOffice.isEmpty else { return }
        litDOffice = true; defer { litDOffice = false }
        await relire()
        for (l, e) in aLireDOffice {
            guard officePermise, !horsLigne, !Task.isCancelled, officeFaites < bib.ia.officeMax, !plafondAtteint else { return }
            // Deux appareils ouverts ensemble (A2206) : ce que l'autre a lu, écarté ou éteint se sait avant de payer.
            if let relever {
                guard await relever(), officePermise, officeFaites < bib.ia.officeMax else { return }
                guard aLireDOffice.contains(where: { $0.l.id == l.id }) else { continue }
            }
            let D = LectureDemandee(l, e), T = D.texte
            let r: ReponseIA
            switch await demander(DemandeIA(.lire, prompt: D.prompt(bib.ia.consignes[.lire] ?? "", article: false),
                                            bibliotheque: e.commun.bibliotheque, pmid: D.pmid, cle: IA.cleLecture(l.id)), office: bib.ia.officeMax) {
            case .success(let x): r = x
            case .failure(let x) where x.code == "deja": continue   // un autre appareil la lit : ni panne ni plafond
            case .failure: return
            }
            bib.lectureRecue(l, e, D, IA.objet(r.texte).map { IA.lire($0, texte: T, source: r.resume, article: false) })
            _ = await relever?()   // la marque part tout de suite
            await attendre(1500)
        }
    }

    // MARK: - Les termes de la veille (A1045, A1090)

    public func termes(_ e: ElementVeille, _ sujets: [String]) async -> [String]? {
        guard case .success(let r) = await demanderMesh(e, sujets) else { return nil }
        return IA.objet(r).flatMap { IA.mesh($0, sujets.count) }
    }
    private func demanderMesh(_ e: ElementVeille, _ S: [String]) async -> Result<String, RefusIA> {
        guard let c = bib.ia.cle, peutTermes(e) else { return .failure(RefusIA("refuse")) }
        var b: [String: JSON] = ["a": "ask", "task": "mesh", "prompt": .string(IA.demandeMesh(titre: e.titre, sujets: S)), "provider": .string(c.f.rawValue),
                                 "model": .string(c.modele), "cap": .number(Double(bib.ia.plafond))]
        if let l = e.bibliotheque { b["lib"] = .string(l) }
        return await appeler(b).flatMap { j in j["text"].chaine.map(Result.success) ?? .failure(RefusIA("forme")) }
    }
    public func peutTermes(_ e: ElementVeille) -> Bool { peut(.lire, bibliotheque: e.bibliotheque) && !plafondAtteint }
}
