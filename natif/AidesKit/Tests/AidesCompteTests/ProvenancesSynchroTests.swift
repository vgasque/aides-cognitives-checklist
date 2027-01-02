import Foundation
import Testing
@testable import AidesModele
import AidesMoteur
@testable import AidesBibliotheque
@testable import AidesCompte

/// A2152 : les sources des lignes face au serveur qui les remet (`src_garde`, A1588).
@Suite("Synchro · sources des lignes") @MainActor struct ProvenancesSynchroTests {
    static let note: JSON = ["k": "note", "n": "Réunion de mars"]
    static let lignes: JSON = [["id": "l1", "t": "a", "s": [note]]]

    func serveur() -> FauxServeur { let s = FauxServeur(); s.garde = true; return s }
    func appareil(_ s: FauxServeur) async throws -> (Bibliotheque, Synchronisation) {
        let b = Bibliotheque(dossier: dossierNeuf()), k = Compte(transport: s, coffre: CoffreMemoire())
        try await k.verifierCode("v@exemple.fr", "12345678")
        return (b, Synchronisation(compte: k, bibliotheque: b))
    }
    func poser(_ s: FauxServeur, protocole: Bool, src: Bool) {
        var d: [String: JSON] = protocole ? ["id": "p1", "title": "Brûlures", "body": "a", "docs": [], "updatedBy": "collegue@exemple.fr"]
            : ["id": "f1", "v": 4, "title": "ACR", "updatedBy": "collegue@exemple.fr", "start": "b1"]
        func x(_ o: [String: JSON]) -> JSON { var o = o; if src { o["src"] = [Self.note] }; return .object(o) }
        if protocole { if src { d["lines"] = Self.lignes } } else {
            d["items"] = [x(["id": "i1", "role": "do", "do": "Masser"])]; d["blocks"] = [x(["id": "b1", "kind": "do", "items": ["i1"]])]
            d["timers"] = [x(["id": "t1", "label": "Cycle", "type": "interval", "seconds": 120])]; d["counters"] = [x(["id": "n1", "label": "Chocs"])]
        }
        let id = protocole ? "p1" : "f1"
        s.sous { s.tables[protocole ? "protocols" : "cognitive_aids"]![id] = ["id": .string(id), "owner": "u1", "library_id": .null, "deleted_at": .null,
                                                                              "updated_at": .string(Horodatage.iso(1_700_000_000_000)), "data": .object(d)] }
    }
    func sourcee(_ a: Aide?) -> Bool {
        guard let a else { return false }
        let n = [Provenance(Self.note)!]
        return a.items[0].provenances == n && a.blocs[0].provenances == n && a.minuteurs[0].provenances == n && a.compteurs[0].provenances == n
    }

    @Test func modifierIciGardeLesSourcesAuServeur() async throws {
        let s = serveur(); poser(s, protocole: true, src: true); poser(s, protocole: false, src: true)
        let (b, y) = try await appareil(s); await y.passer()
        #expect(b.protocole("p1")?.lignes?.count == 1 && sourcee(b.aide("f1")))
        var a = b.aide("f1")!; a.commun.titre = "ACR adulte"; a.commun.modifieLe += 1; b.enregistrer(a)
        var p = b.protocole("p1")!; p.texte = "a\nb"; b.enregistrer(p)
        await y.passer(); await y.passer()
        let d = s.sous { (s.tables["protocols"]!["p1"]!["data"], s.tables["cognitive_aids"]!["f1"]!["data"]) }
        #expect(d.0["lines"] == Self.lignes && d.0["body"] == "a\nb" && d.1["items"].tableau?.first?["src"] == [Self.note] && d.1["title"] == "ACR adulte")
        #expect(b.versions(de: "p1").isEmpty && b.versions(de: "f1").isEmpty && b.aEnvoyer.isEmpty)
    }

    /// Un retrait voulu part en liste vide ; rangée absente au serveur, elle ne revient pas.
    @Test func unRetraitVouluNeRevientPas() async throws {
        let s = serveur(); poser(s, protocole: true, src: true)
        let (b, y) = try await appareil(s); await y.passer()
        var p = b.protocole("p1")!; p.lignes = []; b.enregistrer(p)
        #expect(b.protocole("p1")?.lignes == [])
        await y.passer(); await y.passer()
        #expect(s.sous { s.tables["protocols"]!["p1"]!["data"].objet?["lines"] } == nil && b.protocole("p1")?.lignes?.isEmpty ?? true)
        #expect(b.versions(de: "p1").isEmpty && b.aEnvoyer.isEmpty)
    }

    /// Reçus par la version d'avant : relus une fois, sans rien renvoyer, sans toucher à la date, puis plus jamais.
    @Test func relusUneFoisApresLaMiseAJour() async throws {
        let s = serveur(); poser(s, protocole: true, src: true); poser(s, protocole: false, src: true)
        let (b, y) = try await appareil(s); await y.passer()
        b.perdreProvenancesPourEssai()
        #expect(b.protocole("p1")?.lignes == nil && !sourcee(b.aide("f1")))
        let n = s.sous { s.appels.count }
        await y.passer()
        let apres = s.sous { Array(s.appels.dropFirst(n)) }
        #expect(b.protocole("p1")?.lignes?.count == 1 && sourcee(b.aide("f1")))
        #expect(b.aEnvoyer.isEmpty && !apres.contains { ($0.hasPrefix("POST") || $0.hasPrefix("PATCH")) && ($0.contains("protocols") || $0.contains("cognitive_aids")) })
        #expect(b.protocole("p1")?.commun.modifieLe == 1_700_000_000_000 && b.envoi.srcRelues == Synchro.tables)
        let m = s.sous { s.appels.count }
        await y.passer()
        #expect(!s.sous { s.appels.dropFirst(m).contains { $0.contains("data-%3E") } })
    }

    /// L'aide d'une session vive ne change pas sous elle (règle 11), et la relecture se refera.
    @Test func jamaisSousUneSessionVive() async throws {
        let s = serveur(); poser(s, protocole: false, src: true)
        let (b, y) = try await appareil(s); await y.passer()
        b.perdreProvenancesPourEssai()
        _ = b.demarrer(b.aide("f1")!)
        await y.passer()
        #expect(!sourcee(b.aide("f1")) && !b.envoi.srcRelues.contains("cognitive_aids"))
    }

    /// Un refus (filtre inconnu d'un serveur) n'arrête ni l'envoi ni la réception.
    @Test func uneRelectureRefuseeNArretePasLaSynchro() async throws {
        let s = serveur(); poser(s, protocole: true, src: true)
        let (b, y) = try await appareil(s); await y.passer()
        b.perdreProvenancesPourEssai(); s.sous { s.refuseProvenances = true }
        var p = b.protocole("p1")!; p.texte = "b"; b.enregistrer(p)
        for _ in 0..<5 { await y.passer() }
        #expect(y.etat == .ok && s.sous { s.tables["protocols"]!["p1"]!["data"]["body"] } == "b")
        #expect(s.sous { s.appels.filter { $0.contains("data-%3E") }.count } == 3)   // trois essais par lancement, pas plus
    }

    /// LE DÉFAUT (A2152). Éditeur ouvert, une minute sans frappe : la synchro nous rend notre propre texte, daté d'une
    /// milliseconde de plus (une source remise), signé de nous. Ce n'est pas la version d'un autre.
    @Test(arguments: [true, false]) func notreTexteRedateNEstPasCeluiDUnAutre(_ protocole: Bool) async throws {
        let s = serveur(); poser(s, protocole: protocole, src: true)
        let (b, y) = try await appareil(s); await y.passer()
        b.perdreProvenancesPourEssai(); b.provenancesRelues("protocols"); b.provenancesRelues("cognitive_aids")
        let id = protocole ? "p1" : "f1"
        func deuxPassages() async { await y.passer(); await y.passer() }
        if protocole {
            let e = EditeurProtocole(b.protocole(id)!, neuf: false, bibliotheque: b)
            e.modifier { $0.texte = "b" }; e.enregistrer()
            let avant = b.protocole(id)!.commun.modifieLe
            await deuxPassages()
            #expect(b.protocole(id)!.commun.modifieLe > avant)   // le décor du défaut est bien là
            e.modifier { $0.texte = "c" }; e.enregistrer()
            await deuxPassages()
            #expect(b.versions(de: id).map { $0.donnees["body"].chaine } == ["a"])
            e.rendreOrigine()
            #expect(b.protocole(id)?.texte == "a" && b.protocole(id)?.lignes?.count == 1)
            await deuxPassages()
            #expect(s.sous { s.tables["protocols"]![id]!["data"]["body"] } == "a")
        } else {
            let e = EditeurAide(b.aide(id)!, bibliotheque: b)
            e.modifier { $0.commun.titre = "B" }; e.enregistrer()
            let avant = b.aide(id)!.commun.modifieLe
            await deuxPassages()
            #expect(b.aide(id)!.commun.modifieLe > avant)
            e.modifier { $0.commun.titre = "C" }; e.enregistrer()
            await deuxPassages()
            #expect(b.versions(de: id).map { $0.donnees["title"].chaine } == ["ACR"])
            e.rendreOrigine()
            #expect(b.aide(id)?.titre == "ACR" && sourcee(b.aide(id)))
        }
    }

    /// L'autre côté du même défaut : le texte d'un collègue, arrivé sous l'éditeur, est toujours gardé, et ✕ ne l'efface pas.
    @Test func leTexteDUnCollegueResteGarde() async throws {
        let s = serveur(); poser(s, protocole: true, src: true)
        let (b, y) = try await appareil(s); await y.passer()
        let e = EditeurProtocole(b.protocole("p1")!, neuf: false, bibliotheque: b)
        s.sous {
            var l = s.tables["protocols"]!["p1"]!.objet!, d = l["data"]!.objet!
            d["body"] = "du collègue"; l["data"] = .object(d); l["updated_at"] = .string(Horodatage.iso(1_700_000_100_000)); s.tables["protocols"]!["p1"] = .object(l)
        }
        await y.passer()
        let f = EditeurProtocole(b.protocole("p1")!, neuf: false, bibliotheque: b)   // ouvert sur ce texte : rien à rendre
        e.modifier { $0.texte = "de moi" }; e.enregistrer()
        #expect(b.versions(de: "p1").contains { $0.donnees["body"].chaine == "du collègue" })
        f.modifier { $0.texte = "ailleurs" }; f.enregistrer()
        var l = b.protocole("p1")!; l.texte = "du collègue, encore"; l.commun.modifieLe += 1000; b.enregistrer(l)
        f.rendreOrigine()
        #expect(b.protocole("p1")?.texte == "du collègue, encore")
    }

    /// Une source ajoutée ailleurs remplace la nôtre sans version : « Versions » garde des textes, pas des sources.
    @Test func uneSourceAjouteeAilleursNeFaitPasDeVersion() async throws {
        let s = serveur(); poser(s, protocole: true, src: false)
        let (b, y) = try await appareil(s); await y.passer()
        s.sous {
            var l = s.tables["protocols"]!["p1"]!.objet!, d = l["data"]!.objet!
            d["lines"] = Self.lignes; d["updatedBy"] = "autre@exemple.fr"; l["data"] = .object(d); l["updated_at"] = .string(Horodatage.iso(1_700_000_100_000)); s.tables["protocols"]!["p1"] = .object(l)
        }
        await y.passer()
        #expect(b.protocole("p1")?.lignes?.count == 1 && b.versions(de: "p1").isEmpty && b.aEnvoyer.isEmpty)
    }

    /// Un fichier d'ailleurs : la source suit le protocole qui entre avec elle, et perd le document qui n'est pas venu.
    @Test func importerFaitSuivreLesIdentifiants() throws {
        let b = Bibliotheque(dossier: dossierNeuf())
        let lot = Echange.Lot(fiches: [["id": "f1", "v": 4, "title": "ACR", "items": [["id": "i1", "role": "do", "do": "Masser",
                                       "src": [["k": "proto", "e": "p1", "l": "l1"], ["k": "proto", "e": "px", "q": "z"]]]], "blocks": [["id": "b1", "kind": "do", "items": ["i1"]]]]],
                              protocoles: [["id": "p1", "title": "P", "body": "a", "docs": [["id": "a1", "name": "x.pdf", "size": 3]],
                                            "lines": [["id": "l1", "t": "a", "s": [["k": "pdf", "d": "a1", "q": "mot"]]]]]],
                              categories: [], memeEspace: false, documents: [:])
        _ = b.importer(lot, garder: ["f:0", "p:0"])
        let p = try #require(b.protocoles.first { $0.titre == "P" }), a = try #require(b.aides.first { $0.titre == "ACR" && $0.items.first?.provenances != nil })
        #expect(p.id != "p1" && a.items[0].provenances?.map(\.element) == [p.id, "px"] && a.items[0].provenances?[0].ligne == "l1")
        #expect(p.lignes?[0].provenances.map(\.json) == [["k": "pdf", "q": "mot"]])
    }

    /// Ni l'invité d'un partage, ni le poignet ne reçoivent un texte d'origine ou un nom de document (règle 15).
    @Test func lePartageEtLaMontreNeLesPortentPas() {
        let a = Migration.aide(["id": "f1", "v": 4, "title": "A", "start": "b1", "items": [["id": "i1", "role": "do", "do": "x", "src": [Self.note]]],
                                "blocks": [["id": "b1", "kind": "do", "items": ["i1"], "src": [Self.note]]],
                                "timers": [["id": "t1", "label": "T", "type": "interval", "seconds": 60, "src": [Self.note]]], "counters": [["id": "n1", "label": "C", "src": [Self.note]]]])
        func texte(_ j: JSON) -> String { String(decoding: j.ecrire(), as: UTF8.self) }
        #expect(texte(a.json).contains("Réunion de mars"))
        #expect(!texte(Relais.projection(a.json)).contains("\"src\"") && Relais.projection(a.json)["items"].tableau?.count == 1)
        let m = MiroirMontre.de([(Session(aide: a, debut: .now), a)])
        #expect(!texte(m.entrees[0].aide).contains("\"src\"") && m.entrees[0].aideLue.items.count == 1)
    }
}
