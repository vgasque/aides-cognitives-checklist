import Testing
import Foundation
@testable import AidesBibliotheque
import AidesModele

@Test("Une tâche du suivi garde la forme de la PWA (sanitizeSuiviItem) et écarte ce qui n'est pas sûr") func suiviForme() {
    let j: JSON = .array([
        .object(["id": .string("su1"), "ent": .string("f1"), "k": .string("task"), "at": .number(5),
                 "t": .object(["type": .string("revoir"), "prio": .string("1"), "due": .string("2026-01-02"), "done": .number(0)])]),
        .object(["id": .string("su1"), "ent": .string("f1"), "k": .string("task")]),          // doublon
        .object(["id": .string("__proto__"), "ent": .string("f1"), "k": .string("task")]),     // clé interdite
        .object(["id": .string("su2"), "ent": .string("f1"), "k": .string("autre")]),          // nature inconnue
        .object(["id": .string("su3"), "ent": .string("f1"), "k": .string("task"),
                 "t": .object(["prio": .number(7), "due": .string("demain"), "type": .string("x")])]),
    ])
    let s = Suivi.lire(j)
    #expect(s.map(\.id) == ["su1", "su3"])
    #expect(s[0].prio == 1 && s[0].type == .revoir && s[0].echeance == "2026-01-02")
    #expect(s[1].prio == 2 && s[1].echeance.isEmpty && s[1].type == .autre)
    #expect(Suivi.lire(.array(s.map(\.json))) == s)
}

@Test("« À faire » : le retard en tête, puis par priorité ; une tâche en retard ne change pas de priorité (A625, A851)") func suiviAFaire() {
    let jour = ISO8601DateFormatter().date(from: "2026-12-27T12:00:00Z")!
    let a = ElementSuivi(ent: "f1", corps: "a", prio: 3, echeance: "2026-12-01", maintenant: jour)
    let b = ElementSuivi(ent: "f1", corps: "b", prio: 1, maintenant: jour)
    var c = ElementSuivi(ent: "f1", corps: "c", prio: 2, maintenant: jour); c.fait = 1
    let d = ElementSuivi(ent: "absent", corps: "d", maintenant: jour)
    let r = Suivi.aFaire([a, b, c, d], existe: { $0 == "f1" }, maintenant: jour)
    #expect(r.enRetard.map(\.corps) == ["a"] && r.enRetard[0].prio == 3)
    #expect(r.parPrio[1]?.map(\.corps) == ["b"] && r.parPrio[3]?.isEmpty == true)
    #expect(r.faites.map(\.corps) == ["c"])
}

@MainActor @Test("Le suivi se pose sur un élément, se coche, se relit du disque") func suiviDisque() throws {
    let d = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    let b = Bibliotheque(dossier: d)
    let id = b.aides[0].id
    b.ajouterTache(ElementSuivi(ent: id, type: .revoir, corps: "doses", prio: 1))
    b.ajouterTache(ElementSuivi(ent: "inexistant", corps: "x"))
    #expect(b.suivi.count == 1 && b.taches(de: id).count == 1)
    #expect(b.suivi[0].tete == "À revoir : doses")
    b.basculerFait(b.suivi[0].id)
    #expect(b.taches(de: id).isEmpty && b.aFaire.faites.count == 1)
    let b2 = Bibliotheque(dossier: d)
    #expect(b2.suivi.count == 1 && b2.suivi[0].fait > 0)
    b2.supprimerSuivi(b2.suivi[0].id)
    #expect(Bibliotheque(dossier: d).suivi.isEmpty)
}

@Test("Une tâche nomme l'élément qu'elle vise par son titre d'aujourd'hui (A2047)") func suiviTeteCible() {
    let t = ElementSuivi(ent: "f1", type: .confronter, corps: "les doses")
    #expect(t.tete(cible: "RFE 2025").hasSuffix("« RFE 2025 » : les doses"))
    #expect(t.tete(cible: nil) == t.tete)
    #expect(ElementSuivi(ent: "f1", corps: "").tete == "Tâche")
}

@MainActor @Test("Cochée, une tâche dit par qui ; rouverte, elle l'oublie (suiviDone, A2135)") func suiviFaitPar() throws {
    let d = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: d) }
    let b = Bibliotheque(dossier: d)
    b.ajouterTache(ElementSuivi(ent: b.aides[0].id, corps: "doses"))
    let id = b.suivi[0].id
    b.basculerFait(id, par: "a@exemple.fr"); #expect(b.suivi[0].par == "a@exemple.fr")
    b.basculerFait(id); #expect(b.suivi[0].fait == 0 && b.suivi[0].par.isEmpty)
    b.basculerFait(id); #expect(b.suivi[0].par == "moi")
}

@MainActor @Test("Une tâche d'équipe ne se pose que sur un élément de sa bibliothèque ; un lecteur n'a rien à revalider (A673, A2135)") func suiviBibliotheque() throws {
    let d = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: d) }
    let b = Bibliotheque(dossier: d)
    b.envoi.partagees = [BibliothequePartagee(id: "l1", nom: "SMUR", role: .editeur), BibliothequePartagee(id: "l2", nom: "Réa", role: .editeur)]
    var x = try #require(b.aides.first)
    x.commun.bibliotheque = "l1"; x.commun.statut = .validee; x.commun.valideLe = "2020-01-01"; x.commun.revoirTousLes = 12
    b.enregistrer(x)
    for l in ["l1", "l2", nil] { var t = ElementSuivi(ent: x.id, corps: l ?? "moi"); t.lib = l; b.ajouterTache(t) }
    #expect(Set(b.taches(de: x.id).map(\.corps)) == ["l1", "moi"])
    #expect(b.aRevalider.map(\.id).contains(x.id))
    // A2153 (`reviewDue`) : l'échéance se regarde quel que soit le statut ; une rangée de brouillon, elle, dit « brouillon ».
    for (s, rangee) in [(Statut.aRelire, true), (.brouillon, false)] {
        x.commun.statut = s; b.enregistrer(x)
        #expect(b.aRevalider.map(\.id).contains(x.id)); #expect(Revision.rangeeEchue(x.commun) == rangee)
    }
    b.envoi.partagees = [BibliothequePartagee(id: "l1", nom: "SMUR", role: .lecteur)]
    #expect(!b.aRevalider.map(\.id).contains(x.id))
}

// MARK: - La page « Suivi » (A2200)

@MainActor private func atelierSuivi() throws -> (Bibliotheque, Aide) {
    let b = Bibliotheque(dossier: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
    b.envoi.partagees = [BibliothequePartagee(id: "l1", nom: "SMUR", role: .editeur)]
    var x = try #require(b.aides.first)
    x.commun.bibliotheque = "l1"; x.commun.statut = .validee; x.commun.valideLe = "2020-01"; x.commun.revoirTousLes = 12
    b.enregistrer(x)
    return (b, x)
}

@MainActor @Test("Moi · Équipe · Tout filtre les tâches et les échéances (A2200)") func suiviFiltre() throws {
    let (b, x) = try atelierSuivi()
    var eq = ElementSuivi(ent: x.id, corps: "équipe"); eq.lib = "l1"
    b.ajouterTache(eq); b.ajouterTache(ElementSuivi(ent: x.id, corps: "moi"))
    #expect(b.suiviEnEquipe)
    #expect(b.aFaire(.moi).parPrio[2]?.map(\.corps) == ["moi"] && b.aFaire(.equipe).parPrio[2]?.map(\.corps) == ["équipe"])
    #expect(b.aFaire(.tout).parPrio[2]?.count == 2)
    #expect(b.aRevalider(.equipe).map(\.id) == [x.id] && !b.aRevalider(.moi).contains { $0.id == x.id })
}

@Test("« Regrouper par élément » garde l'ordre de la première tâche de chacun (A2200)") func suiviParElement() {
    let L = [("f2", "a"), ("f1", "b"), ("f2", "c")].map { ElementSuivi(ent: $0.0, corps: $0.1) }
    let g = Suivi.parElement(L)
    #expect(g.map(\.ent) == ["f2", "f1"] && g[0].taches.map(\.corps) == ["a", "c"])
}

@MainActor @Test("Une note s'écrit, se lit sur son élément et n'est jamais « à faire » ; une tâche liée se lit des deux côtés (A2200)") func suiviNotes() throws {
    let (b, x) = try atelierSuivi()
    let y = try #require(b.aides.first { $0.id != x.id })
    b.ajouterTache(.note(ent: x.id, corps: "Le chariot est au box 2"))
    var etrangere = ElementSuivi.note(ent: y.id, corps: "ailleurs"); etrangere.lib = "l1"
    b.ajouterTache(etrangere)
    var t = ElementSuivi(ent: y.id, type: .fusion, corps: ""); t.ref = x.id
    b.ajouterTache(t)
    #expect(b.notes(de: x.id).map(\.corps) == ["Le chariot est au box 2"])
    #expect(b.notes(de: y.id).isEmpty, "une note d'équipe ne se lit que sur un élément de sa bibliothèque")
    #expect(b.aFaire(.tout).parPrio[2]?.map(\.id) == [t.id])
    #expect(b.liees(a: x.id).map(\.id) == [t.id] && b.liees(a: y.id).isEmpty)
    b.basculerFait(t.id)
    #expect(b.liees(a: x.id).isEmpty && b.faites(de: y.id).map(\.id) == [t.id])
    let n = try #require(b.notes(de: x.id).first)
    #expect(n.json["t"].objet == nil && ElementSuivi(json: n.json)?.k == .note)
}

@MainActor @Test("« Revalider » : le mois courant, l'état d'avant gardé, et jamais deux fois (A1579, A2200)") func suiviRevalider() throws {
    let (b, x) = try atelierSuivi()
    let jour = ISO8601DateFormatter().date(from: "2027-01-15T12:00:00Z")!
    #expect(b.revalider(x.id, maintenant: jour) == "2027-01")
    #expect(b.aide(x.id)?.commun.valideLe == "2027-01")
    #expect(b.versions(de: x.id).first?.donnees["validatedAt"].chaine == "2020-01")
    #expect(!b.aRevalider.contains { $0.id == x.id } && b.revalider(x.id, maintenant: jour) == nil)
}

@MainActor @Test("Une collection « À revoir » se convertit en tâches, une fois (A613, A2200)") func suiviConvertir() throws {
    #expect(Suivi.conversion("Mes favoris") == nil)
    #expect(Suivi.conversion("À fusionner")?.type == .fusion && Suivi.conversion("À compléter")?.type == .completer)
    #expect(Suivi.conversion("À faire d’abord")?.prio == 1 && Suivi.conversion("À faire d’abord")?.type == .autre)
    let (b, x) = try atelierSuivi()
    b.creerCollection("À revoir", ids: [x.id])
    let col = try #require(b.collectionsAConvertir.first)
    #expect(b.convertir(col) == 1 && b.taches(de: x.id).map(\.type) == [.revoir])
    #expect(b.collectionsAConvertir.isEmpty && b.convertir(col) == 0)
}
