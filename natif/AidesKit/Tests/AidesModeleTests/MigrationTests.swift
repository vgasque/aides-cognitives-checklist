import Foundation
import Testing
@testable import AidesModele

@Suite("Garde-fous")
struct GardeFousTests {
    @Test func identifiants() {
        #expect(GardeFous.idSur("abc_DEF-09"))
        #expect(!GardeFous.idSur(""))
        #expect(!GardeFous.idSur(String(repeating: "a", count: 65)))
        #expect(!GardeFous.idSur("a b"))
        #expect(GardeFous.reference("__proto__") == nil)
        #expect(GardeFous.reference("ok-1") == "ok-1")
        #expect(GardeFous.id(.number(3), prefixe: "b").hasPrefix("b"))
    }

    @Test func texteBorneSansCouperUnePaire() {
        #expect(GardeFous.texte("abcdef", max: 3) == "abc")
        // « 😀 » vaut deux unités UTF-16 : à 1, on ne coupe pas la paire.
        #expect(GardeFous.texte("😀x", max: 1) == "")
        #expect(GardeFous.texte("😀x", max: 2) == "😀")
        #expect(GardeFous.texte(.null) == "")
        #expect(GardeFous.texte(.number(12)) == "12")
    }

    @Test func couleurs() {
        #expect(GardeFous.couleur("#abc") == "#abc")
        #expect(GardeFous.couleur("#abcde") == GardeFous.couleurParDefaut)
        #expect(GardeFous.couleur("red") == GardeFous.couleurParDefaut)
    }

    @Test func images() {
        #expect(GardeFous.image("data:image/png;base64,iVBORw0KGgo=") != nil)
        #expect(GardeFous.image("data:image/svg+xml;base64,PHN2Zz4=") == nil)
        #expect(GardeFous.image("data:image/png;base64,<script>") == nil)
        #expect(GardeFous.image("javascript:alert(1)") == nil)
    }

    @Test(arguments: [
        ("2026-02", "2026-02"), ("202602", "2026-02"), ("022026", "2026-02"), ("02/2026", "2026-02"),
        ("février 2026", "2026-02"), ("janv 25", "2025-01"), ("2026-13", ""), ("", ""), ("n'importe quoi", ""),
    ])
    func dateDeValidation(_ e: String, _ s: String) {
        #expect(GardeFous.dateDeValidation(.string(e)) == s)
    }

    @Test func arrondiCommeJavaScript() {
        #expect(GardeFous.arrondiJS(2.5) == 3)
        #expect(GardeFous.arrondiJS(-2.5) == -2)
        #expect(GardeFous.arrondiJS(.nan) == 0)
    }
}

@Suite("Étapes écrites en texte")
struct EtapeTests {
    @Test func registreEtReponse() {
        let it = Etape.depuisTexte("⚠ RCP immédiate :: 30:2 — sans délai", role: .faire)
        #expect(it.niveau == .critique)
        #expect(it.faire == "RCP immédiate")
        #expect(it.attendu == "30:2 — sans délai")
        #expect(Etape.depuisTexte("△ Allonger", role: .faire).niveau == .vigilance)
        #expect(Etape.depuisTexte("! Vite", role: .faire).niveau == .critique)
        #expect(Etape.depuisTexte(":: seule", role: .faire).faire == "seule")
        #expect(Etape.texte(it) == "⚠ RCP immédiate :: 30:2 — sans délai")
    }
}

@Suite("Migration")
struct MigrationTests {
    @Test func uneDonneeQuelconqueDonneUneAideValide() {
        for j: JSON in [.null, 3, "x", [], ["blocks": "pas un tableau"], ["title": ["objet": 1]]] {
            let a = Migration.aide(j)
            #expect(a.blocs.count == 1)
            #expect(a.depart == a.blocs.first?.id)
            #expect(a.commun.statut == .validee)
        }
    }

    @Test func renommagesEnPlace() {
        let a = Migration.aide(["localInfo": "tél", "references": ["R1"], "validation": "2025-01", "libraryId": "lib1"])
        #expect(a.local == "tél")
        #expect(a.commun.sources == ["R1"])
        #expect(a.commun.valideLe == "2025-01")
        #expect(a.commun.bibliotheque == "lib1")
        #expect(a.extra["localInfo"] == nil)
    }

    @Test func listesV3DeviennentDesRoles() {
        let a = Migration.aide([
            "confirmation": [["groupe": "Critère 1", "regle": "tous"], "A", "B"],
            "notForget": ["Ne pas oublier"], "verify": ["V"], "posology": ["△ **ADRÉNALINE** : 1 mg"], "differentials": ["4H :: hypoxie"],
        ])
        #expect(a.items.filter { $0.role == .critere }.count == 3)
        #expect(a.items.first { $0.role == .critere }?.groupe == .tous)
        #expect(a.items.first { $0.role == .faire }?.memoire == true)
        #expect(a.items.first { $0.role == .repere }?.niveau == .vigilance)
        #expect(a.items.first { $0.role == .differentiel }?.attendu == "hypoxie")
    }

    @Test func referencesPendantesRetirees() {
        let a = Migration.aide([
            "blocks": [
                ["id": "b1", "kind": "do", "items": ["i1"], "next": "absent", "timer": "t-absent"],
                ["id": "b1", "kind": "decision", "options": [["label": "x", "target": "b1"]]],
            ],
            "items": [["id": "i1", "do": "x", "starts": "t-absent", "poso": "rien", "review": "rien"]],
            "start": "absent",
        ])
        #expect(a.blocs.count == 2)
        #expect(a.blocs[0].id == "b1")
        #expect(a.blocs[1].id != "b1")               // id en double régénéré
        #expect(a.blocs[0].suivant == nil)
        #expect(a.blocs[0].minuteur == nil)
        #expect(a.item("i1")?.lance == nil)
        #expect(a.item("i1")?.repereLie == nil)
        #expect(a.item("i1")?.revue == nil)
        #expect(a.depart == "b1")
    }

    @Test func idsDeMinuteursUniques() {
        let a = Migration.aide(["timers": [["id": "t", "type": "interval", "seconds": 60], ["id": "t"]],
                                "counters": [["id": "n", "step": 0], ["id": "n", "step": "3"]]])
        #expect(a.minuteurs[0].id == "t")
        #expect(a.minuteurs[1].id != "t")
        #expect(a.compteurs[0].pas == 1)
        #expect(a.compteurs[1].pas == 3)
    }

    /// `vital` : gardé seulement s'il vaut strictement `true`, sur un minuteur de cycle ; écrit seulement s'il est vrai.
    @Test func minuteurVital() {
        let a = Migration.aide(["timers": [["id": "a", "type": "interval", "seconds": 120, "vital": true],
                                           ["id": "b", "type": "interval", "seconds": 60, "vital": "true"],
                                           ["id": "c", "type": "stopwatch", "vital": true],
                                           ["id": "d", "type": "interval", "seconds": 60]]])
        #expect(a.minuteurs.map(\.vital) == [true, false, false, false])
        #expect(a.minuteurs[0].json["vital"] == .bool(true))
        #expect(a.minuteurs[3].json["vital"] == .null)
        #expect(Migration.aide(a.json).minuteurs[0].vital)
    }

    @Test func champsInconnusBornes() {
        var j: [String: JSON] = ["futur": "ok", "gros": .string(String(repeating: "x", count: 3000)), "a b": "clé non sûre"]
        for i in 0..<20 { j["k\(i)"] = 1 }
        let a = Migration.aide(.object(j))
        #expect(a.extra["futur"] == "ok")
        #expect(a.extra["gros"] == nil)
        #expect(a.extra["a b"] == nil)
        #expect(a.extra.count == Migration.inconnusMaxCles)
    }

    @Test func sansPiege() {
        let a = Migration.aide(["toString": "x", "title": "T", "valueOf": 1])
        #expect(a.titre == "T")
        #expect(a.extra.isEmpty)
    }

    @Test func protocole() {
        let p = Migration.protocole(["title": "P", "body": .string(String(repeating: "a", count: 60_000)),
                                     "videos": [["id": "v1", "mime": "video/mp4", "size": 10], ["id": "v1", "mime": "video/mp4"],
                                                ["id": "v2", "mime": "video/avi"]]])
        #expect(p.texte.count == Migration.texteProtocoleMax)
        #expect(p.videos.map(\.id) == ["v1"])
    }
}

@Suite("Exemples")
struct ExemplesTests {
    @Test func lesDeuxAidesSeChargent() throws {
        let ex = Exemples.aides()
        #expect(ex.count == 2)
        let acr = try #require(ex.first { $0.commun.code == "ACR" })
        #expect(acr.minuteurs.first?.metronome == 110)
        #expect(acr.minuteurs.first?.arret == "RACS")
        #expect(acr.minuteurs.first?.arretVers != nil)
        #expect(acr.blocs.contains { $0.nature == .revue })
        #expect(acr.blocs.contains { !$0.jalons.isEmpty })
    }

    /// Ce que l'app écrit, la migration le relit à l'identique (format partagé avec la PWA).
    @Test func allerRetourStable() {
        for a in Exemples.aides() {
            let relue = Migration.aide(a.json)
            #expect(relue == a)
            #expect(relue.json.ecrire(trie: true) == a.json.ecrire(trie: true))
        }
    }

    /// Le fichier d'exemples, tel qu'écrit par la PWA, est déjà à la forme que l'app écrit.
    @Test func memeFormeQueLaPWA() throws {
        let url = try #require(Bundle.module.url(forResource: "exemples", withExtension: "json"))
        let brut = try #require(JSON.lire(try Data(contentsOf: url))?.tableau)
        for (b, a) in zip(brut, Exemples.aides()) {
            var attendu = try #require(b.objet)
            attendu["order"] = a.json["order"]; attendu["updatedAt"] = a.json["updatedAt"]
            #expect(JSON.object(attendu).ecrire(trie: true) == a.json.ecrire(trie: true))
        }
    }
}
