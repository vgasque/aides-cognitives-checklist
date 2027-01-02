import Foundation
import AidesModele

/// Une écriture de la file « À traiter » (A1283, A1289 ; A2205), au format de la PWA (`sanitizeAtr`), sur cet appareil
/// seulement. Rien n'y est perdu en route : les questions et vos réponses commencées, l'échec et la consigne, et ce qui
/// s'écrivait quand l'app a été fermée revient « interrompu », à relancer.
public struct EcritureIA: Sendable, Equatable, Identifiable {
    public enum Etat: String, Sendable { case ecrit, questions, echec, prete }
    public static let max = 6

    public var id: String, etat: Etat, genre: EcrireIA.Genre
    public var le: Double
    public var titre: String
    public var fournisseur: IA.Fournisseur?
    public var consigne = ""
    /// Ce que l'IA a rendu : le JSON d'une aide, le texte d'un protocole.
    public var texte = ""
    /// Le texte des sources, et leur nom en une ligne.
    public var source = "", libelle = "", aSource = false
    public var bibliotheque: String?
    /// Nil : la catégorie que l'IA a nommée.
    public var categorie: String?
    public var code = "", erreur = "", reponse = ""
    public var tours: [EcrireIA.Echange] = []
    public var questions: [EcrireIA.Question] = []
    /// Ce qu'elle a dit au lieu d'écrire, et votre réponse commencée.
    public var dit = "", maReponse = ""
    public var doutes: [EcrireIA.Doute] = []
    public var protocole: ProtocoleSource?
    /// La relecture d'office ; nil : elle n'a pas abouti (`refusRelecture` dit pourquoi).
    public var remarques: [EcrireIA.Remarque]?
    public var ecartees = 0, refusRelecture = ""

    public init(id: String = Identifiant.nouveau("atr"), etat: Etat = .ecrit, genre: EcrireIA.Genre, le: Double, titre: String = "", fournisseur: IA.Fournisseur? = nil) {
        self.id = id; self.etat = etat; self.genre = genre; self.le = le; self.titre = titre; self.fournisseur = fournisseur
    }

    public var nomIA: String { fournisseur?.nom ?? "l’IA" }
    /// `IA_TITRE_KO`.
    public var titreEchec: String {
        switch code {
        case "coupe": genre == .aide ? "L’aide est trop longue pour une réponse" : "Le protocole est trop long pour une réponse"
        case "plafond": "Plafond du jour atteint"
        case "reseau", "fournisseur": "Pas de réponse"
        case "illisible": "Réponse illisible"
        case "interrompu": "Écriture interrompue"
        case "src": "Sources à rajouter"
        case "annule": "Annulée"
        case "delai": "Pas de réponse à temps"
        default: genre == .aide ? "L’aide n’a pas pu être écrite" : "Le protocole n’a pas pu être écrit"
        }
    }
    /// `iaRelancable` : un refus qui ne changera pas de lui-même ne se relance pas.
    public var relancable: Bool { etat == .echec && !["cle", "modele", "refuse", "regle", "niveau", "bibliotheque", "config", "refus", "change", "plafond", "src"].contains(code) }
    /// Trop long, ou trop lent : une partie des sources ou une consigne plus étroite aide.
    public var tropGrande: Bool { code == "coupe" || code == "delai" }

    // MARK: - Le fichier

    public var json: JSON {
        func s(_ x: String) -> JSON { .string(x) }
        var o: [String: JSON] = ["id": s(id), "etat": s(etat.rawValue), "k": s(genre.rawValue), "at": .number(le), "titre": s(titre), "p": s(fournisseur?.rawValue ?? ""), "txt": s(texte),
                                 "src": aSource ? ["txt": s(source), "lbl": s(libelle)] : .null,
                                 "dest": ["lib": bibliotheque.map(JSON.string) ?? .null, "cat": s(categorie ?? "~garder")],
                                 "err": s(erreur), "remErr": s(refusRelecture), "remEc": .number(Double(ecartees)), "cons": s(consigne), "ek": s(code), "rep": s(reponse),
                                 "tours": .array(tours.map(\.json)), "dout": .array(doutes.map(\.json)), "rem": remarques.map { .array($0.map(\.json)) } ?? .null]
        if let p = protocole { o["srcP"] = ["id": s(p.id), "h": s(p.empreinte), "at": .number(Double(p.date))] }
        if etat == .questions {
            o["qs"] = questions.isEmpty ? .null : .array(questions.map(\.json)); o["dit"] = s(dit)
            if questions.isEmpty { o["dr"] = s(maReponse) }
        }
        return .object(o)
    }
    private static let sigRx = Apprendre.Rx(#"^[0-9a-z]{1,16}\z"#)
    public static func lues(_ v: JSON, maintenant: Double = Date.now.timeIntervalSince1970 * 1000) -> [EcritureIA] {
        (v.tableau ?? []).prefix(max).compactMap { lue($0, maintenant: maintenant) }
    }
    private static func lue(_ x: JSON, maintenant: Double) -> EcritureIA? {
        func t(_ v: JSON, _ n: Int) -> String { Apprendre.prefixe(v.texteJS, n) }
        func quest(_ v: JSON) -> [EcrireIA.Question] {
            (v.tableau ?? []).prefix(EcrireIA.questionsMax).compactMap { q in
                guard let s = q["q"].chaine, !Apprendre.trim(s).isEmpty else { return nil }
                return .init(t(q["q"], 600), t(q["pr"], 400), reponse: t(q["r"], 600), autre: q["au"] == .bool(true))
            }
        }
        guard x.objet != nil, let id = GardeFous.reference(x["id"]), let e = Etat(rawValue: x["etat"].chaine ?? "") else { return nil }
        var o = EcritureIA(id: id, etat: e == .ecrit ? .echec : e, genre: x["k"] == "p" ? .protocole : .aide, le: x["at"].estNul ? maintenant : x["at"].nombreJS ?? maintenant,
                           titre: t(x["titre"], 200), fournisseur: IA.Fournisseur(rawValue: x["p"].chaine ?? ""))
        o.texte = t(x["txt"], 200_000)
        if x["src"].objet != nil { o.aSource = true; o.source = t(x["src"]["txt"], EcrireIA.sourcesMax); o.libelle = t(x["src"]["lbl"], 300) }
        o.bibliotheque = GardeFous.reference(x["dest"]["lib"])
        o.categorie = x["dest"]["cat"] == "~garder" ? nil : GardeFous.reference(x["dest"]["cat"])
        o.erreur = t(x["err"], 300); o.refusRelecture = t(x["remErr"], 300); o.consigne = t(x["cons"], EcrireIA.consigneMax)
        o.code = t(x["ek"], 20); o.reponse = t(x["rep"], EcrireIA.reponseMax)
        o.ecartees = Int(Swift.max(0, min(30, (x["remEc"].nombreJS ?? 0).rounded(.down))))
        if e == .ecrit { o.code = "interrompu"; o.erreur = "L’application a été fermée pendant l’écriture." }
        o.tours = (x["tours"].tableau ?? []).suffix(EcrireIA.toursGardes).filter { $0.objet != nil }.map { v in
            let q = quest(v["qs"])
            return .init(questions: q, dit: q.isEmpty ? t(v["dit"], EcrireIA.ditMax) : "", reponse: q.isEmpty ? t(v["r"], 2000) : "", tout: v["ok"] == .bool(true))
        }
        if e == .questions {
            o.questions = quest(x["qs"])
            if o.questions.isEmpty {
                o.dit = t(x["dit"], EcrireIA.ditMax); o.maReponse = t(x["dr"], 2000)
                if Apprendre.trim(o.dit).isEmpty { return nil }
            }
        }
        o.doutes = EcrireIA.doutes(x["dout"])
        if let p = GardeFous.reference(x["srcP"]["id"]), let h = x["srcP"]["h"].chaine, sigRx.t(h) {
            o.protocole = ProtocoleSource(id: p, empreinte: h, date: GardeFous.entierSur(Swift.max(0, x["srcP"]["at"].nombreJS ?? 0).rounded(.down)))
        }
        o.remarques = x["rem"].tableau.map { $0.prefix(12).compactMap { r in
            guard let ty = EcrireIA.Remarque.Sorte(rawValue: r["type"].chaine ?? "") else { return nil }
            return .init(type: ty, cite: t(r["cite"], 320), texte: t(r["texte"], 240), source: r["ou"] == "source")
        } }
        if e == .prete && o.texte.isEmpty { return nil }
        return o
    }
}

/// L'aide qu'une revue montre, et ce qu'on en sait (A1278).
public struct RevueAide: Sendable {
    public var aide: Aide
    /// Où ses valeurs ont été cherchées ; vide : aucune source dans l'app.
    public var source: String, libelle: String
    public var valeurs: (n: Int, absentes: [EcrireIA.ValeurAbsente])?
    public var doutes: [EcrireIA.Doute]
    public init(_ a: Aide, source: String, libelle: String, doutes: [EcrireIA.Doute] = []) {
        aide = a; self.source = source; self.libelle = libelle; self.doutes = doutes
        valeurs = source.isEmpty ? nil : EcrireIA.valeursAbsentes(a, source: EcrireIA.norme(source))
    }
    /// Ce qu'un doute cite, retrouvé à la lettre : dans l'aide, sinon dans la source ; une citation introuvable se tait.
    public enum Lieu: Sendable, Equatable { case aide(String), source, aucun }
    public func lieu(_ cite: String) -> Lieu {
        let c = IA.norme(cite)
        guard !c.isEmpty else { return .aucun }
        if let l = EcrireIA.lignes(aide).first(where: { IA.norme($0.ou + " · " + $0.v).contains(c) }) { return .aide(l.ou) }
        return IA.norme(source).contains(c) ? .source : .aucun
    }
    /// Le bloc d'une ligne (« Bloc « X » — option » est le bloc X), son rang dans l'aide ; nil : avant le parcours.
    public func bloc(_ ou: String) -> Int? {
        aide.blocs.firstIndex { b in
            let t = EcrireIA.nomBloc(b)
            return ou == t || ou == t + " — option"
        }
    }
}

extension Bibliotheque {
    /// Une écriture rendue, ou des questions, attendent quelqu'un (`atrN`).
    public var ecrituresPretes: Int { ecritures.filter { $0.etat == .prete || $0.etat == .questions }.count }
    public func ecriture(_ id: String?) -> EcritureIA? { ecritures.first { $0.id == id } }

    public func poserEcriture(_ x: EcritureIA) {
        if let i = ecritures.firstIndex(where: { $0.id == x.id }) { guard ecritures[i] != x else { return }; ecritures[i] = x } else {
            ecritures.insert(x, at: 0)
            if ecritures.count > EcritureIA.max { ecritures.removeLast(ecritures.count - EcritureIA.max) }
        }
        enregistrerEcritures()
    }
    public func retirerEcriture(_ id: String) {
        guard ecriture(id) != nil else { return }
        ecritures.removeAll { $0.id == id }; enregistrerEcritures()
    }

    /// L'aide rendue, telle qu'elle entrera : par le chemin de tout import (règle 5), en brouillon quel que soit l'état
    /// qu'elle se donne, étiquetée « avec une IA », et liée au protocole d'où elle vient (`revueOuvrir`).
    static func lotEcrit(_ x: EcritureIA) -> Echange.Lot? {
        switch x.genre {
        case .aide:
            guard case .success(var lot) = Echange.lire(Data(x.texte.utf8), ia: true), var o = lot.fiches.first?.objet else { return nil }
            o["ai"] = true; o["status"] = "draft"; o["srcP"] = nil; o["validatedAt"] = nil
            if let p = x.protocole {
                o["srcP"] = ["id": .string(p.id), "h": .string(p.empreinte), "at": .number(Double(p.date))]
                o["links"] = .array((o["links"]?.tableau ?? []).filter { $0.chaine != p.id } + [.string(p.id)])
            }
            lot.fiches = [.object(o)]; lot.protocoles = []; lot.memeEspace = false
            return lot
        case .protocole:
            let md = EcrireIA.texteProtocole(x.texte)
            guard !md.isEmpty else { return nil }
            let t = EcrireIA.titre(de: md), corps = md.split(separator: "\n", maxSplits: 1, omittingEmptySubsequences: false).dropFirst().first.map(String.init) ?? ""
            let o: JSON = ["title": .string(t.isEmpty ? "Sans titre" : t), "body": .string(Apprendre.trim(EcrireIA.sansImages(corps.replacingOccurrences(of: "\t", with: "    ")))), "status": "draft", "ai": true]
            return Echange.Lot(fiches: [], protocoles: [o], categories: [], memeEspace: false, documents: [:])
        }
    }
    public func aideEcrite(_ x: EcritureIA) -> Aide? { x.genre == .aide ? Self.lotEcrit(x)?.fiches.first.map(Migration.aide) : nil }

    /// « Intégrer en brouillon » ; un protocole entre avec ses PDF. Rend l'identifiant de l'élément, l'écriture quitte la file.
    public func integrerEcriture(_ id: String, pieces: [EcrireIA.Piece] = []) -> String? {
        guard sessions.isEmpty, let x = ecriture(id), var lot = Self.lotEcrit(x) else { return nil }
        if x.genre == .protocole {
            var docs: [JSON] = []
            for p in pieces where p.estPDF && docs.count < Self.maxDocuments {
                guard let d = p.octets, d.count <= Self.maxPDF else { continue }
                let n = Identifiant.nouveau("a")
                lot.documents[n] = d; docs.append(["id": .string(n), "name": .string(p.nom), "size": .number(Double(d.count))])
            }
            if var o = lot.protocoles[0].objet, !docs.isEmpty { o["docs"] = .array(docs); lot.protocoles[0] = .object(o) }
        }
        let cle = x.genre == .aide ? "f:0" : "p:0", ici = ecritDans(x.bibliotheque)
        let r = importer(lot, garder: [cle], destinations: [cle: ici ? x.categorie.map(DestinationImport.categorie) ?? .garder : .garder], espace: ici ? x.bibliotheque : nil)
        guard let neuf = r.ajoutees.first else { return nil }
        retirerEcriture(id)
        return neuf
    }

    // MARK: - Le protocole source (A1285-A1287)

    public struct EtatSource: Sendable { public var protocole: Protocole, change: Bool, depuis: Double }
    /// `aideSrcEtat` : nil sans protocole source sur l'appareil.
    public func source(de a: Aide) -> EtatSource? {
        guard let s = a.protocoleSource, let p = protocole(s.id), p.commun.supprimeLe == nil else { return nil }
        return EtatSource(protocole: p, change: EtatReprendre.empreinte(p.texte) != s.empreinte, depuis: p.commun.modifieLe)
    }
    public static func suivi(_ p: Protocole) -> ProtocoleSource {
        ProtocoleSource(id: p.id, empreinte: EtatReprendre.empreinte(p.texte), date: GardeFous.entierSur((p.commun.modifieLe > 0 ? p.commun.modifieLe : maintenant).rounded(.down)))
    }
    /// « Marquer comme revue » : l'aide suit la version actuelle de son protocole.
    public func suivreSourceActuelle(_ id: String) {
        guard let a = aide(id), ecrit(id), let e = source(de: a), e.change else { return }
        var b = a
        b.protocoleSource = Self.suivi(e.protocole); b.commun.modifieLe = Self.maintenant
        enregistrer(b)
    }
    /// Un protocole dont l'IA peut écrire une aide : son texte n'est pas vide, sa bibliothèque est ouverte à l'IA.
    public func peutEcrireAide(depuis p: Protocole) -> Bool {
        p.commun.supprimeLe == nil && bibliothequeOuverteIA(p.commun.bibliotheque) && !Apprendre.trim(p.texte).isEmpty
    }
    public var protocolesPourAide: [Protocole] { catalogue.visibles.compactMap { if case .protocole(let p) = $0, peutEcrireAide(depuis: p) { p } else { nil } } }
    /// `aideIaProtoSrc` : le protocole entier, ou un de ses chapitres, tel qu'il part.
    public static func textePourSource(_ p: Protocole, chapitre i: Int?) -> String {
        let C = Apprendre.chapitres(p.texte)
        if let i, C.indices.contains(i) { return EcrireIA.textePourSource(titre: p.titre + " — " + C[i].t, C[i].md) }
        return EcrireIA.textePourSource(titre: p.titre, p.texte)
    }
    /// Les sources d'une aide qui existe (`revueExistante`) : son protocole source, sinon ses protocoles liés ; nil : ses PDF.
    public func sourcesPourRevoir(_ a: Aide) -> (texte: String, libelle: String)? {
        func nom(_ p: Protocole) -> String { let t = Apprendre.trim(p.titre); return t.isEmpty ? "protocole" : t }
        if let e = source(de: a) { return (Self.textePourSource(e.protocole, chapitre: nil), EcrireIA.libelleSources([nom(e.protocole)])) }
        let P = a.commun.liens.compactMap { protocole($0) }.filter { $0.commun.supprimeLe == nil && !Apprendre.trim($0.texte).isEmpty }.prefix(3)
        guard !P.isEmpty else { return nil }
        return (EcrireIA.texteSources(P.map { (nom($0), Self.textePourSource($0, chapitre: nil)) }), EcrireIA.libelleSources(P.map(nom)))
    }
}
