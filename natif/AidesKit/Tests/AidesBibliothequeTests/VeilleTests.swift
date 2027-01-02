import Foundation
import Testing
import AidesModele
@testable import AidesBibliotheque

/// La veille (A2202), comparée aux vecteurs de la PWA (`natif/outils/vecteurs-veille.mjs`).
@Suite("La veille, comme la PWA")
struct VeilleTests {
    static let v: JSON = JSON.lire(try! Data(contentsOf: Bundle.module.url(forResource: "vecteurs-veille", withExtension: "json")!))!
    var v: JSON { Self.v }
    static var t0: Date { Date(timeIntervalSince1970: v["t0"].nombre! / 1000) }
    static func l(_ x: JSON) -> [String] { (x.tableau ?? []).compactMap(\.chaine) }
    func l(_ x: JSON) -> [String] { Self.l(x) }
    func d(_ x: JSON) -> [String: String] { (x.objet ?? [:]).compactMapValues(\.chaine) }

    @Test func leTitreEtLesSources() {
        for c in v["titres"].tableau! {
            let t = c["t"].chaine!
            #expect(Veille.motsDuTitre(t) == l(c["mots"]), "mots « \(t) »")
            #expect(Veille.siglesDuTitre(t) == l(c["sigles"]), "sigles « \(t) »")
            #expect(Veille.partiesDuTitre(t) == l(c["parties"]), "parties « \(t) »")
            #expect(Veille.expression(t) == c["expr"].chaine, "expression « \(t) »")
            #expect(Veille.cleAuto(titre: t, sources: []) == c["cle"].chaine, "clé « \(t) »")
            #expect(Veille.motsFrancais(t) == l(c["fr"]), "mots français « \(t) »")
        }
        for c in v["sources"].tableau! { #expect(Veille.pmids(l(c["s"])) == l(c["r"])) }
        for c in v["termes"].tableau! { #expect(Veille.terme(c["t"].chaine!) == c["r"].chaine) }
        for c in v["sujets"].tableau! {
            let S = Veille.sujets(c["c"].chaine!)
            #expect(S == l(c["r"])); #expect(Veille.cleSujets(S) == c["k"].chaine); #expect(S.map(Veille.cleSujet) == l(c["ks"]))
        }
    }

    @Test func lesRequetes() {
        for c in v["requetes"].tableau! {
            let t = l(c["t"]), ou = c["ou"] == .bool(true)
            if let r = c["reco"].chaine { #expect(Veille.requeteReco(t, ou: ou) == r); continue }
            #expect(Veille.requete(t, toutes: c["sc"].chaine == "all", suivies: l(c["so"]), parmi: Veille.societes, ou: ou) == c["r"].chaine)
        }
        for c in v["depuis"].tableau! { #expect(Veille.depuis(c["v"].chaine!, maintenant: Self.t0) == c["r"].chaine) }
        #expect(Veille.lienDeRecherche("(\"a b\"[x])", "2026/01/01") == v["web"].chaine)
        #expect(Veille.societes.map { [$0.id, $0.nom, $0.ta, $0.url] } == v["societes"].tableau!.map { [$0["id"], $0["n"], $0["ta"], $0["url"]].map(\.texteJS) })
    }

    @Test func lesTermesEtLesRapprochements() {
        for c in v["rangs"].tableau! { #expect(Veille.rang(l(c["t"])).rawValue == c["r"].chaine, "\(c["t"])") }
        for c in v["pres"].tableau! {
            let x = c["x"].objet!.mapValues { Int($0.nombre!) }, n = Int(c["n"].nombre!)
            #expect(Veille.termesSurs(x, n) == l(c["a"]))
            #expect(Veille.propositions(x, n).map { [$0.terme, String($0.n)] } == c["s"].tableau!.map { $0.tableau!.map(\.texteJS) })
        }
        for c in v["reporter"].tableau! {
            let r = Veille.reporter(l(c["a"]), l(c["z"]), d(c["d"]))
            #expect(r.d == d(c["r"])); #expect(r.deplaces.map { [$0.de, $0.vers] } == c["m"].tableau!.map(l))
        }
        for c in v["en"].tableau! { #expect(Veille.rejointEn(c["t"].chaine!, c["x"].chaine!) == (c["r"] == .bool(true)), "\(c)") }
        for c in v["fr"].tableau! { #expect(Veille.rejointFr(Veille.motsFrancais(c["t"].chaine!), c["x"].chaine!) == (c["r"] == .bool(true)), "\(c)") }
    }

    @Test func lEtatReluEtEnvoye() {
        for c in v["lus"].tableau! { memes(EtatVeille.lu(c["x"]).json, c["r"], "lu") }
        for c in v["sorties"].tableau! { memes(EtatVeille.lu(c["x"]).aEnvoyer, c["r"], "envoyé") }
        for c in v["lus"].tableau! { let e = EtatVeille.lu(c["x"]); #expect(EtatVeille.lu(e.json) == e) }
    }

    @Test func laFusionDeDeuxAppareils() {
        for (i, c) in v["fusions"].tableau!.enumerated() {
            let m = EtatVeille.fusion(EtatVeille.lu(c["l"]), c["r"])
            memes(EtatVeille.lu(m.v.json).json, c["v"], "fusion \(i)")
            #expect(m.change == (c["change"] == .bool(true)), "fusion \(i) : change")
            #expect(m.pousse == (c["pousse"] == .bool(true)), "fusion \(i) : pousse")
            #expect(m.recherche == (c["rech"] == .bool(true)), "fusion \(i) : recherche")
        }
    }

    @Test func lEquipe() {
        var q = EquipeVeille()
        for (b, x) in v["equipeSt"].objet! { q.st[b] = x.objet!.mapValues { .init(s: EquipeVeille.issue($0["s"].chaine)!, a: $0["at"].nombre!) } }
        for c in v["equipe"].tableau! {
            let r = q.decide(c["L"].tableau.map { $0.compactMap(\.chaine) }, c["k"].chaine!)
            let j: JSON = r.map { ["s": .string($0.s.rawValue), "at": .number($0.a), "lib": .string($0.lib)] } ?? .null
            #expect(j == c["r"], "\(c)")
        }
        #expect(EquipeVeille.lu(q.json) == q)
    }

    /// Une recherche entière, rejouée : mêmes adresses demandées, même état, mêmes parutions dans les mêmes onglets.
    @MainActor @Test func uneRechercheEntiere() async throws {
        for c in v["passes"].tableau! {
            let nom = c["nom"].chaine!, dossier = FileManager.default.temporaryDirectory.appendingPathComponent("vl-" + UUID().uuidString)
            defer { try? FileManager.default.removeItem(at: dossier) }
            try FileManager.default.createDirectory(at: dossier, withIntermediateDirectories: true)
            try c["aides"].ecrire().write(to: dossier.appendingPathComponent("aides.json"))
            try c["protos"].ecrire().write(to: dossier.appendingPathComponent("protocoles.json"))
            try c["avant"].ecrire().write(to: dossier.appendingPathComponent("veille.json"))
            let b = Bibliotheque(dossier: dossier), F = FauxPubMed(reponses: v["reponses"], coupes: Set(l(c["coupes"])))
            let R = RechercheVeille(b, lecture: F, attendre: { _ in }, horloge: { Self.t0 })
            await R.chercher(force: c["force"] == .bool(true))
            // Les deux listes (HAS, Crossref) partent en parallèle : seul l'ordre des requêtes à PubMed compte.
            let lus = await F.lus, ncbi: (String) -> Bool = { $0.contains("eutils") }
            #expect(lus.filter(ncbi) == l(c["urls"]).filter(ncbi), "\(nom) : adresses de PubMed")
            #expect(Set(lus) == Set(l(c["urls"])), "\(nom) : toutes les adresses")
            #expect(R.panne == (c["panne"] == .bool(true)), "\(nom) : panne")
            func sansDate(_ x: JSON) -> JSON { var o = x.objet!; o["cu"] = nil; return .object(o) }
            memes(sansDate(EtatVeille.lu(b.veille.json).json), sansDate(EtatVeille.lu(c["apres"]).json), nom)
            let C = CalculVeille(b.veille, b.calculVeille.els, maintenant: Self.t0)
            #expect(C.liste(.lire).map(\.id) == l(c["lire"]), "\(nom) : à lire")
            for o in [CalculVeille.Onglet.enAvant, .lues, .ecartees] { #expect(C.liste(o).map(\.id) == l(c["onglets"][o.rawValue]), "\(nom) : \(o)") }
            #expect(C.toutes.count == c["items"].tableau!.count)
            for (x, y) in zip(C.toutes, c["items"].tableau!) {
                #expect([x.id, x.els.map(\.id).joined(separator: ","), C.source(x), Veille.lien(x.id, x.p)] == [y.tableau![0].chaine!, l(y.tableau![1]).joined(separator: ","), y.tableau![2].chaine!, y.tableau![3].chaine!], "\(nom)")
            }
            #expect(C.els.map(\.id) == c["els"].tableau!.map { $0["id"].chaine! })
            for (e, x) in zip(C.els, c["els"].tableau!) {
                #expect(C.termes(e) == l(x["t"]), "\(nom) : termes de \(e.id)")
                #expect(C.mode(e.id).rawValue == x["m"].chaine)
                #expect(C.cause(e) ?? "" == x["c"].chaine, "\(nom) : cause de \(e.id)")
                let s: [CalculVeille.Section: String] = [.aRegler: "regl", .auto: "auto", .main: "man", .non: "off"]
                #expect(s[C.section(e)] == x["sec"].chaine, "\(nom) : section de \(e.id)")
                let P = C.perimetre(e)
                #expect((P == nil) == (x["p"].objet == nil), "\(nom) : périmètre de \(e.id)")
                if let P {
                    #expect(P.termes == l(x["p"]["t"]))
                    #expect(P.rangees.map { [$0.s, $0.t, $0.etat.rawValue, $0.voisin, $0.par, $0.choisi ? "true" : "false"] } == x["p"]["r"].tableau!.map { $0.tableau!.map(\.texteJS) }, "\(nom) : périmètre de \(e.id)")
                }
            }
        }
    }

    /// Jamais tant qu'elle n'est pas activée, en pause, hors ligne, ni pendant une session.
    @MainActor @Test func riensansAccord() async throws {
        let dossier = FileManager.default.temporaryDirectory.appendingPathComponent("vl-" + UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dossier) }
        let b = Bibliotheque(dossier: dossier), F = FauxPubMed(reponses: .null, coupes: [])
        let R = RechercheVeille(b, lecture: F, attendre: { _ in })
        #expect(!b.veille.active); await R.chercher(force: true); #expect(await F.lus.isEmpty)
        b.reglerVeille { $0.active = true; $0.pause = "inf" }
        await R.chercher(force: true); #expect(await F.lus.isEmpty)
        b.reglerVeille { $0.pause = "" }; R.horsLigne = true
        await R.chercher(force: true); #expect(await F.lus.isEmpty)
        R.horsLigne = false
        _ = b.demarrer(b.aides[0])
        await R.chercher(force: true); #expect(await F.lus.isEmpty)
    }

    @MainActor @Test func lesGestes() throws {
        let c = v["passes"].tableau![0], dossier = FileManager.default.temporaryDirectory.appendingPathComponent("vl-" + UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dossier) }
        try FileManager.default.createDirectory(at: dossier, withIntermediateDirectories: true)
        try c["aides"].ecrire().write(to: dossier.appendingPathComponent("aides.json"))
        try c["protos"].ecrire().write(to: dossier.appendingPathComponent("protocoles.json"))
        try c["apres"].ecrire().write(to: dossier.appendingPathComponent("veille.json"))
        let b = Bibliotheque(dossier: dossier)
        let n = b.calculVeille.aLire, x = b.calculVeille.liste(.lire)[0]
        b.marquerLue([x]); #expect(b.calculVeille.aLire == n - 1); #expect(b.calculVeille.liste(.lues).map(\.id) == [x.id])
        b.remettre(x); #expect(b.calculVeille.aLire == n)
        b.mettreEnAvant(x.id); #expect(b.calculVeille.liste(.enAvant).map(\.id) == [x.id])
        b.ecarter(x); #expect(b.calculVeille.liste(.enAvant).isEmpty)
        let y = b.calculVeille.liste(.lire)[0], e = y.els[0]
        b.confronter(y, e); b.confronter(y, e)
        #expect(b.taches(de: e.id).filter { $0.type == .confronter }.count == 1); #expect(b.calculVeille.effectif(y).s == .confronter)
        let reste = try #require(b.calculVeille.liste(.ecartees).first { $0.p.rang == .reste })
        b.remettre(reste); #expect(b.calculVeille.liste(.lire).contains { $0.id == reste.id })
        #expect(b.reglerElements(["a0", "a1", "zz"], suivre: false) == 2); #expect(b.calculVeille.mode("a0") == .non)
        #expect(b.reglerElements(["a0", "a1", "a2"], suivre: true) == 2)
        #expect(!b.suivreSociete(nom: "X", revue: "", site: "http://x")); #expect(b.suivreSociete(nom: "EUSEM", revue: "Eur J Emerg Med", site: ""))
        #expect(Bibliotheque(dossier: dossier).veille == b.veille)   // tout est sur le disque
    }

    /// Deux JSON égaux ; sinon, le chemin de chaque différence.
    func memes(_ a: JSON, _ b: JSON, _ quoi: String) {
        var D: [String] = []
        func va(_ x: JSON, _ y: JSON, _ ch: String) {
            guard D.count < 8, x != y else { return }
            if let p = x.objet, let q = y.objet { for k in Set(p.keys).union(q.keys).sorted() { va(p[k] ?? .string("(absent)"), q[k] ?? .string("(absent)"), ch + "." + k) } }
            else if let p = x.tableau, let q = y.tableau, p.count == q.count { for (i, z) in zip(p, q).enumerated() { va(z.0, z.1, ch + "[\(i)]") } }
            else { D.append(ch + " : " + String(String(decoding: x.ecrire(), as: UTF8.self).prefix(200)) + " ≠ " + String(String(decoding: y.ecrire(), as: UTF8.self).prefix(200))) }
        }
        va(a, b, "")
        #expect(D.isEmpty, "\(quoi) : \(D.joined(separator: " | "))")
    }
}

actor FauxPubMed: LectureVeille {
    let reponses: [String: String], coupes: Set<String>
    private(set) var lus: [String] = []
    init(reponses: JSON, coupes: Set<String>) { self.reponses = (reponses.objet ?? [:]).compactMapValues(\.chaine); self.coupes = coupes }
    func lire(_ adresse: String) async throws -> Data {
        lus.append(adresse)
        guard !coupes.contains(adresse), let r = reponses[adresse] else { throw RechercheVeille.Panne.reponse }
        return Data(r.utf8)
    }
}
