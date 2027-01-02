import Foundation
import Observation
import AidesModele
import AidesBibliotheque

/// ÉCRIRE, EN DIALOGUE ET SANS CUL-DE-SAC (A1289 ; A2205) : un tour d'écriture (`iaEcrireTour`), rejoué tel quel pour
/// répondre aux questions de l'IA, pour réessayer, ou après une fermeture de l'app. Tout ce qui n'aboutit pas devient un
/// état de la file « À traiter » ; rien ne bloque l'app, et rien ne se dit pendant une session (règle 11).
@MainActor @Observable
public final class EcrivainIA {
    /// Ce qu'on a donné à l'IA, gardé tant que l'app est ouverte : les fichiers ne vont jamais dans la file.
    public struct Sources: Sendable, Equatable {
        public var genre: EcrireIA.Genre
        /// Le protocole pris pour source, et son chapitre (nil : tout).
        public var protocole: String?, chapitre: Int?
        public var pieces: [EcrireIA.Piece] = []
        public var consigne = ""
        public var bibliotheque: String?, categorie: String?
        /// La feuille a été ouverte depuis ce protocole : il est la seule source.
        public var depuisProtocole = false
        public init(_ g: EcrireIA.Genre, protocole: String? = nil, bibliotheque: String? = nil, categorie: String? = nil, depuisProtocole: Bool = false) {
            genre = g; self.protocole = protocole; self.bibliotheque = bibliotheque; self.categorie = categorie; self.depuisProtocole = depuisProtocole
        }
    }
    /// Où en est un tour : 2, l'écriture ; 4, la relecture.
    public struct Avancee: Sendable, Equatable { public var etape: Int = 2; public var depuis: Date; public var repare: Bool = false }

    public private(set) var avancees: [String: Avancee] = [:]
    @ObservationIgnored private var envois: [String: (envoi: EcrireIA.Envoi, bibliotheque: String?)] = [:]
    @ObservationIgnored private var sources: [String: Sources] = [:]
    @ObservationIgnored private var taches: [String: Task<Void, Never>] = [:]
    @ObservationIgnored private let bib: Bibliotheque
    @ObservationIgnored private let service: ServiceIA
    @ObservationIgnored private let attendre: @Sendable (Int) async -> Void

    public init(_ b: Bibliotheque, _ s: ServiceIA, attendre: @escaping @Sendable (Int) async -> Void = { try? await Task.sleep(for: .milliseconds($0)) }) {
        bib = b; service = s; self.attendre = attendre
        b.surEcritureRetiree = { [weak self] in self?.oublier($0) }
    }

    public func enCours(_ id: String) -> Bool { taches[id] != nil }
    /// Les fichiers joints ne sont que sur l’appareil où la demande a été faite, et tant que l’app y est ouverte.
    public func aSesSources(_ id: String) -> Bool { sources[id] != nil }
    public func pieces(_ id: String) -> [EcrireIA.Piece] { sources[id]?.pieces ?? [] }

    // MARK: - Lancer

    /// Ce qui partirait : le texte des sources et les fichiers, chez qui sert.
    public func envoi(_ S: Sources) -> EcrireIA.Envoi {
        var L: [(nom: String, texte: String)] = []
        if S.genre == .aide, let p = bib.protocole(S.protocole) { L.append((p.titre.isEmpty ? "protocole" : p.titre, Bibliotheque.textePourSource(p, chapitre: S.chapitre))) }
        L += S.pieces.filter { !$0.texte.isEmpty }.map { ($0.nom, $0.texte) }
        let t = EcrireIA.texteSources(L)
        return service.fournisseur.map { EcrireIA.envoi($0, S.pieces, texte: t) } ?? EcrireIA.Envoi(texte: t)
    }
    /// Pourquoi rien ne peut partir ; nil : tout va bien.
    private func refus(_ S: Sources, _ E: EcrireIA.Envoi) async -> String? {
        if !bib.sessions.isEmpty { return "Pas pendant une session." }
        guard service.branchee, let f = service.fournisseur else { return IA.message("modele", nil) }
        if S.genre == .aide, let p = bib.protocole(S.protocole), !bib.bibliothequeOuverteIA(p.commun.bibliotheque) { return "Ce protocole est dans une bibliothèque fermée à l’IA." }
        if !bib.bibliothequeOuverteIA(S.bibliotheque) { return "Cette bibliothèque est fermée à l’IA : choisissez où l’écrire." }
        if service.plafondAtteint { await service.relire(); if service.plafondAtteint { return IA.message("plafond", f, max: bib.ia.plafond) } }
        if !E.suffit {
            return f.litPDF ? "Les sources n’ont pas de texte à lire."
                : f.nom + " ne lit que du texte : ces sources n’en ont pas assez (des images, ou des pages scannées). Joignez un PDF avec du texte" + (S.genre == .aide ? ", ou un protocole." : ".")
        }
        return nil
    }
    /// `aideEcrire`, `protoEcrire`. `remplace` : l'échec qu'on reprend avec moins de sources, retiré seulement maintenant.
    public func lancer(_ S: Sources, remplace: String? = nil) async -> Result<String, EchecLancement> {
        if bib.ecritures.count - (remplace == nil ? 0 : 1) >= EcritureIA.max {
            return .failure(EchecLancement(message: "\(EcritureIA.max) textes attendent déjà dans « À traiter » : intégrez-en ou retirez-en un d’abord."))
        }
        let E = envoi(S)
        if let r = await refus(S, E) { return .failure(EchecLancement(message: r)) }
        let p = S.genre == .aide ? bib.protocole(S.protocole) : nil
        let noms = (p.map { [$0.titre.isEmpty ? "protocole" : $0.titre] } ?? []) + S.pieces.map(\.nom)
        let c = Apprendre.trim(S.consigne)
        var x = EcritureIA(genre: S.genre, le: Date.now.timeIntervalSince1970 * 1000,
                           titre: !c.isEmpty ? Apprendre.prefixe(c, 80) : noms.first.map { "D’après «\u{a0}\($0)\u{a0}»" } ?? "", fournisseur: service.fournisseur)
        x.consigne = Apprendre.prefixe(c, EcrireIA.consigneMax)
        x.aSource = true; x.source = E.texte; x.libelle = EcrireIA.libelleSources(noms)
        x.bibliotheque = S.bibliotheque; x.categorie = S.categorie
        x.protocole = p.map(Bibliotheque.suivi)
        if let remplace { retirer(remplace) }
        envois[x.id] = (E, p != nil ? p?.commun.bibliotheque : S.bibliotheque)
        sources[x.id] = S
        bib.poserEcriture(x)
        partir(x.id)
        return .success(x.id)
    }
    public struct EchecLancement: Error, Equatable { public var message: String }

    public func retirer(_ id: String) {
        oublier(id); bib.retirerEcriture(id); partager()
    }
    private func oublier(_ id: String) {
        taches[id]?.cancel(); taches[id] = nil
        envois[id] = nil; sources[id] = nil; avancees[id] = nil
    }
    /// Le compte l’apprend tout de suite : un autre appareil le montre, ou cesse de le montrer.
    private func partager() { Task { [service] in await service.partagerTextes?() } }
    public func repondre(_ id: String, tout: Bool = false) {
        guard var x = bib.ecriture(id), x.etat == .questions, taches[id] == nil else { return }
        var t = x.questions.isEmpty ? EcrireIA.Echange(dit: x.dit, reponse: tout ? "" : Apprendre.prefixe(Apprendre.trim(x.maReponse), 2000))
            : EcrireIA.Echange(questions: x.questions.map { .init($0.q, $0.propose, reponse: tout || !($0.autre || $0.propose.isEmpty) ? "" : Apprendre.prefixe(Apprendre.trim($0.reponse), 600)) })
        t.tout = tout
        x.tours = Array((x.tours + [t]).suffix(EcrireIA.toursGardes)); x.questions = []; x.dit = ""; x.maReponse = ""
        bib.poserEcriture(x); partir(id)
    }
    public func reessayer(_ id: String, consigne: String? = nil) {
        guard var x = bib.ecriture(id), x.etat == .echec || x.arretee(), taches[id] == nil else { return }
        if let c = consigne { x.consigne = Apprendre.prefixe(Apprendre.trim(c), EcrireIA.consigneMax); sources[id]?.consigne = x.consigne }
        bib.poserEcriture(x); partir(id)
    }
    /// « Une partie des sources » (`crtPartieS`) : la feuille telle qu'elle était, un chapitre proposé ; après une
    /// fermeture de l'app, le protocole source suffit encore. Nil : il n'y a rien à réduire.
    public func partie(_ id: String) -> Sources? {
        guard let x = bib.ecriture(id) else { return nil }
        var S: Sources
        if let s = sources[id] { S = s }
        else if x.genre == .aide, let p = bib.protocole(x.protocole?.id) {
            S = Sources(.aide, protocole: p.id, bibliotheque: x.bibliotheque, categorie: x.categorie, depuisProtocole: true)
        } else { return nil }
        S.consigne = x.consigne
        if S.chapitre == nil, let p = bib.protocole(S.protocole) {
            let C = Apprendre.chapitres(p.texte)
            if !C.isEmpty { S.chapitre = Apprendre.chapitrePropose(C, []) }
        }
        return S
    }
    public func integrer(_ id: String) -> String? {
        let n = bib.integrerEcriture(id, pieces: pieces(id))
        if n != nil { oublier(id); partager() }
        return n
    }

    // MARK: - Un tour

    private func partir(_ id: String) {
        bib.ecritureIci(id, true)
        taches[id] = Task {
            partager()
            await tour(id)
            guard !Task.isCancelled else { return }
            taches[id] = nil; avancees[id] = nil
            bib.ecritureIci(id, false); partager()
        }
    }
    private func tour(_ id: String) async {
        guard var x = bib.ecriture(id) else { return }
        let K = x.genre == .protocole
        x.etat = .ecrit; x.code = ""; x.erreur = ""; x.questions = []; x.dit = ""
        avancees[id] = Avancee(depuis: .now)
        bib.poserEcriture(x)
        func echec(_ code: String, _ mot: String) { x.etat = .echec; x.code = code; x.erreur = mot; bib.poserEcriture(x) }
        if !bib.sessions.isEmpty { return echec("session", "Pas pendant une session : réessayez une fois la session terminée.") }
        if service.etat == .inconnu { await service.relire() }
        guard service.branchee, let f = service.fournisseur else { return echec("off", "L’IA n’est plus branchée sur cet appareil : ouvrez «\u{a0}Veille et IA\u{a0}».") }
        if service.horsLigne { return echec("reseau", "Cet appareil n’est pas connecté à Internet.") }
        if service.plafondAtteint { await service.relire(); if service.plafondAtteint { return echec("plafond", IA.message("plafond", f, max: bib.ia.plafond)) } }
        // Un autre fournisseur depuis : les fichiers repartent selon ce qu'IL lit.
        let E = sources[id].map(envoi) ?? envois[id]?.envoi ?? EcrireIA.Envoi(texte: x.source)
        guard E.suffit else { return echec("src", "Les fichiers joints ne sont plus en mémoire (l’application a été relancée) et leur texte ne suffit pas. Recommencez depuis «\u{a0}Avec votre IA\u{a0}».") }
        x.fournisseur = f
        let lib = envois[id].map(\.bibliotheque) ?? x.protocole.flatMap { bib.protocole($0.id)?.commun.bibliotheque } ?? x.bibliotheque
        let prompt = EcrireIA.demande(x.genre, consigne: x.consigne, tours: x.tours, max: service.regle?.tours ?? EcrireIA.toursDefaut)
        func demander() async -> Result<String, RefusIA> { await service.ecrire(x.genre.tache, prompt: prompt, doc: E, bibliotheque: lib, cle: IA.cleEcriture(id)) }
        var r = await demander()
        // Une panne passagère se relance d'elle-même, une fois ; l'app rendue à l'écran après une mise en veille aussi.
        if case .failure(let e) = r, ["reseau", "fournisseur"].contains(e.code), !Task.isCancelled {
            await attendre(3000)
            if !Task.isCancelled {
                avancees[id] = Avancee(depuis: .now)
                let r2 = await demander()
                // « Déjà en cours » : c’est notre premier envoi, que le serveur tient encore ; la panne reste ce qu’il faut dire.
                if r2 != .failure(RefusIA("deja")) { r = r2 }
            }
        }
        guard !Task.isCancelled else { return }
        let brut: String
        switch r {
        case .failure(let e):
            return echec(e.code, e.code == "annule" ? "Annulée." : e.code == "coupe" ? x.genre.Quoi + " dépassait la longueur d’une réponse." : e.code == "deja" ? "Le serveur traite encore une demande pour ce texte. Réessayez dans quelques minutes." : IA.message(e.code, f, max: e.max))
        case .success(let t): brut = t
        }
        x.reponse = Apprendre.prefixe(brut, EcrireIA.reponseMax)
        var lu = K ? EcrireIA.lireProtocole(brut) : EcrireIA.lireAide(brut)
        if lu == .casse, brut.utf16.count <= EcrireIA.reparable {
            avancees[id]?.repare = true
            let r2 = await service.ecrire(x.genre.tache, prompt: EcrireIA.demandeReparer, doc: EcrireIA.Envoi(texte: brut), bibliotheque: lib)
            guard !Task.isCancelled else { return }
            if case .success(let t) = r2 { switch EcrireIA.lireAide(t) { case .aide(let o, let d): lu = .aide(o, d); case .questions(let q): lu = .questions(q); default: break } }
        }
        switch lu {
        case .questions(let q): x.etat = .questions; x.questions = q; return bib.poserEcriture(x)
        case .dit(let d):
            let d = Apprendre.trim(d)
            if d.isEmpty { return echec("vide", f.nom + " a rendu une réponse vide.") }
            x.etat = .questions; x.dit = Apprendre.prefixe(d, EcrireIA.ditMax); return bib.poserEcriture(x)
        case .casse: return echec("illisible", f.nom + " a rendu une aide que l’application ne sait pas lire, même après remise en forme.")
        case .protocole(let md):
            x.texte = md
            let t = EcrireIA.titre(de: md); if !t.isEmpty { x.titre = t }
            x.etat = .prete; return bib.poserEcriture(x)
        case .aide(let o, let d):
            var y = x
            y.texte = String(decoding: o.ecrire(), as: UTF8.self); y.doutes = d
            guard let a = bib.aideEcrite(y), y.texte.utf16.count <= 200_000 else { return echec("illisible", "La réponse n’a pas la forme d’une aide de l’application.") }
            let t = Apprendre.trim(a.titre); if !t.isEmpty { y.titre = Apprendre.prefixe(t, 200) }
            x = y
            // La relecture d'office : les mêmes sources. Son échec n'empêche pas la revue, elle le dit.
            avancees[id] = Avancee(etape: 4, depuis: .now)
            let r = await relecture(a, E, bibliotheque: lib)
            guard !Task.isCancelled else { return }
            x.remarques = r.remarques; x.ecartees = r.ecartees; x.refusRelecture = r.refus
            x.etat = .prete; bib.poserEcriture(x)
        }
    }

    public struct Relecture: Sendable, Equatable { 
        public var remarques: [EcrireIA.Remarque]?, ecartees: Int, refus: String
        public init(remarques: [EcrireIA.Remarque]? = nil, ecartees: Int = 0, refus: String = "") { self.remarques = remarques; self.ecartees = ecartees; self.refus = refus }
    }
    private func relecture(_ a: Aide, _ E: EcrireIA.Envoi, bibliotheque: String?) async -> Relecture {
        switch await service.ecrire("revue", prompt: EcrireIA.demandeRevue(a), doc: E, bibliotheque: bibliotheque) {
        case .failure(let e): return Relecture(refus: e.code == "annule" ? "annulée." : IA.message(e.code, service.fournisseur, max: e.max))
        case .success(let t):
            guard let r = EcrireIA.lireRevue(t, aide: EcrireIA.texte(a), source: E.texte) else { return Relecture(refus: "la réponse n’a pas la forme demandée.") }
            return Relecture(remarques: r.remarques, ecartees: r.ecartees)
        }
    }
    /// « Faire relire par l'IA » une aide qui existe (A1287) : l'aide et le texte de ses sources, rien d'autre.
    public func faireRelire(_ a: Aide, source: String, bibliotheque: String?) async -> Relecture {
        guard service.peutEcrire else { return Relecture(refus: IA.message(bib.sessions.isEmpty ? "modele" : "refuse", service.fournisseur)) }
        if !bib.bibliothequeOuverteIA(bibliotheque) { return Relecture(refus: "cette aide est dans une bibliothèque fermée à l’IA.") }
        if service.plafondAtteint { await service.relire(); if service.plafondAtteint { return Relecture(refus: IA.message("plafond", service.fournisseur, max: bib.ia.plafond)) } }
        return await relecture(a, EcrireIA.Envoi(texte: Apprendre.prefixe(source, EcrireIA.sourcesMax)), bibliotheque: bibliotheque)
    }
}
