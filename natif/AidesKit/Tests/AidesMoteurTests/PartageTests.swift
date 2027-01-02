import Foundation
import Testing
import AidesModele
@testable import AidesMoteur

/// Le noyau du partage de session comparé à la PWA : `natif/outils/vecteurs-partage.mjs` demande `shareFold`,
/// `shareDiff`, `shareCan` et `shareCodeValid` à la source ; ce test rejoue les mêmes entrées.
@Suite("Partage de session (vecteurs de la PWA)")
struct PartageTests {
    static let j: JSON = {
        let url = Bundle.module.url(forResource: "vecteurs-partage", withExtension: "json")!
        return JSON.lire(try! Data(contentsOf: url))!
    }()

    /// Un pli rendu au format de la PWA (les clés absentes là-bas le sont ici aussi).
    static func json(_ p: PliPartage) -> JSON {
        func tr(_ m: [String: PliPartage.Trace]) -> JSON { .object(m.mapValues { ["a": $0.a.map { .string($0) } ?? .null, "t": .number($0.t)] }) }
        var o: [String: JSON] = [
            "checked": .object(Dictionary(uniqueKeysWithValues: p.checked.map { ($0, JSON.bool(true)) })),
            "verified": tr(p.verified), "vgaps": tr(p.vgaps),
            "counters": .object(p.counters.mapValues { .number($0) }),
            "timers": .object(p.timers.mapValues { ["running": .bool($0.running), "elapsedMs": .number($0.elapsedMs), "cycles": .number($0.cycles),
                                                    "anchor": .number($0.anchor), "stoppedAt": .number($0.stoppedAt)] }),
            "nav": .array(p.nav.map { .string($0) }), "navSeq": .array(p.navSeq.map { .number(Double($0)) }),
            "cxb": .object(Dictionary(uniqueKeysWithValues: p.cxb.map { (String($0.key), JSON.object(["id": .string($0.value.id), "t": .number($0.value.t)])) })),
            "events": .array(p.events.map { e in
                var x: [String: JSON] = ["id": .string(e.id), "t": .number(e.t), "ref": e.ref, "a": e.a.map { .string($0) } ?? .null]
                if let v = e.voidAt { x["voidAt"] = .number(v) }
                return .object(x) }),
            "flowEnded": .bool(p.flowEnded),
            "annex": .array(p.annex.map { ["t": .number($0.t), "ref": $0.ref, "a": $0.a.map { .string($0) } ?? .null] }),
            "startedAt": .number(p.startedAt), "exercise": .bool(p.exercise),
        ]
        if let s = p.sessId { o["sessId"] = .string(s) }
        return .object(o)
    }

    /// Un état au format du fil → le pli Swift (les vecteurs de différence en donnent deux).
    static func pli(_ j: JSON) -> PliPartage {
        var p = PliPartage()
        guard j.objet != nil else { return p }
        p.checked = Set(j["checked"].objet!.keys)
        let tr = { (m: JSON) in m.objet!.mapValues { PliPartage.Trace(a: $0["a"].chaine, t: $0["t"].nombre!) } }
        p.verified = tr(j["verified"]); p.vgaps = tr(j["vgaps"])
        p.counters = j["counters"].objet!.mapValues { $0.nombre! }
        p.timers = j["timers"].objet!.mapValues { .init(running: $0["running"].booleen!, elapsedMs: $0["elapsedMs"].nombre!, cycles: $0["cycles"].nombre!,
                                                         anchor: $0["anchor"].nombre!, stoppedAt: $0["stoppedAt"].nombre!) }
        p.events = j["events"].tableau!.map { .init(id: $0["id"].chaine!, t: $0["t"].nombre!, ref: $0["ref"], a: nil, voidAt: $0["voidAt"].nombre) }
        p.nav = j["nav"].tableau!.map { $0.chaine! }
        p.navSeq = j["navSeq"].tableau!.map { Int($0.nombre!) }
        p.cxb = Dictionary(uniqueKeysWithValues: j["cxb"].objet!.map { (Int($0.key)!, PliPartage.Ancre(id: $0.value["id"].chaine!, t: $0.value["t"].nombre!)) })
        p.flowEnded = j["flowEnded"].booleen!
        p.exercise = j["exercise"].booleen!
        p.startedAt = j["startedAt"].nombre!
        return p
    }

    static func fil(_ j: JSON) -> [Partage.EvenementFil] {
        j.tableau!.map { .init(genre: $0["kind"].chaine!, charge: $0["payload"], acteur: $0["actor"].chaine, ts: $0["ts"]) }
    }

    @Test func plis() {
        for (k, v) in Self.j["plis"].tableau!.enumerated() {
            let r = Self.json(Partage.plier(Self.fil(v["ev"])))
            let att = v["pli"]
            for cle in att.objet!.keys.sorted() {
                #expect(r[cle] == att[cle], "pli \(k) : \(cle)\n  swift \(String(decoding: r[cle].ecrire(trie: true), as: UTF8.self))\n  pwa   \(String(decoding: att[cle].ecrire(trie: true), as: UTF8.self))")
            }
            #expect(Set(r.objet!.keys) == Set(att.objet!.keys), "pli \(k) : clés")
        }
    }

    @Test func differences() {
        for (k, v) in Self.j["diffs"].tableau!.enumerated() {
            let r = Partage.difference(Self.pli(v["a"]), Self.pli(v["b"]))
            let att = v["out"].tableau!
            #expect(r.map(\.genre) == att.map { $0["kind"].chaine! }, "différence \(k) : genres")
            let t = { (g: String, c: JSON) in g + " " + String(decoding: c.ecrire(trie: true), as: UTF8.self) }
            #expect(Set(r.map { t($0.genre, $0.charge) }) == Set(att.map { t($0["kind"].chaine!, $0["payload"]) }), "différence \(k) : charges")
        }
    }

    @Test func quiPeutQuoi() {
        let roles = Self.j["roles"].tableau!.map { $0.chaine! }, genres = Self.j["kinds"].tableau!.map { $0.chaine! }
        for (i, r) in roles.enumerated() {
            for (g, ok) in zip(genres, Self.j["can"].tableau![i].tableau!) {
                #expect(Partage.peut(r, g) == ok.booleen!, "\(r) · \(g)")
            }
        }
    }

    @Test func codes() {
        for c in Self.j["codes"].tableau! {
            #expect(Partage.codeValide(c.tableau![0].chaine!) == c.tableau![1].booleen!, "code \(c.tableau![0])")
        }
        #expect(Partage.alphabet.count == 32 && !Partage.alphabet.contains { "01IO".contains($0) })
        #expect(Partage.codeAffiche("abcd efgh") == "ABCD-EFGH")
        #expect(Partage.caracteresFautifs("AB0C1D0E") == ["0", "1"])
        #expect(Partage.codeDuLien("https://x.fr/#j=ABCD-EFGH") == "ABCDEFGH")
        #expect(Partage.codeDuLien("https://x.fr/?j=ABCDEFGH") == nil)
        // La recherche (A2241) : les mêmes formes que `qJoinCode`.
        for q in ["ABCD-EFGH", " abcdefgh ", "abcd efgh", "https://x.fr/#j=ABCD-EFGH"] { #expect(Partage.codeCherche(q) == "ABCDEFGH") }
        for q in ["ACR réfrac", "ABCD--EFGH", "ABC-DEFGH", "ABCDEFG", "ABCD-EFG0", "ABCDEFGHJ", ""] { #expect(Partage.codeCherche(q) == nil) }
    }

    /// Un identifiant fautif reçu n'est jamais recopié : il est remplacé par un neuf (aucun vecteur ne peut figer le hasard).
    @Test func unIdentifiantFautifEstRemplace() {
        let p = Partage.plier([.init(genre: "counter", charge: ["id": "__proto__", "v": 2]),
                               .init(genre: "mark", charge: ["id": "<b>", "t": 1, "ref": ["type": "step", "b": "x y", "i": 0]])])
        #expect(p.counters.count == 1 && p.counters["__proto__"] == nil)
        #expect(p.events.count == 1 && GardeFous.idSur(p.events[0].id) && GardeFous.idSur(p.events[0].ref["b"].chaine!))
        #expect(Partage.amputer(["k": "1:b:0", "label": "texte libre", "t": 3]) == ["k": "1:b:0", "t": 3])
    }

    /// De bout en bout : une session réelle, ses évènements envoyés depuis rien, pliés sur un autre appareil et
    /// appliqués à sa session — le miroir dit la même chose, et ne renvoie rien (pas d'écho).
    @Test func unMiroirFidele() {
        let acr = Exemples.aides().first { $0.commun.code == "ACR" }!
        let t0 = Date(timeIntervalSince1970: 1_800_000_000)
        var hote = Session(aide: acr, debut: t0)
        _ = hote.basculer(0, aide: acr, t: t0.addingTimeInterval(5))
        _ = hote.basculer(1, aide: acr, t: t0.addingTimeInterval(6))
        if let c = acr.compteurs.first { hote.incrementer(c.id, aide: acr, t: t0.addingTimeInterval(7)) }
        hote.horodater("texte libre de l'hôte", t: t0.addingTimeInterval(8))
        _ = hote.continuer(aide: acr, t: t0.addingTimeInterval(9))
        let envoi = Partage.difference(PliPartage(), PliPartage(session: hote))
        #expect(!envoi.isEmpty)
        // Ce qui part ne porte aucun texte libre (règle 15).
        for e in envoi { #expect(!String(decoding: e.charge.ecrire(), as: UTF8.self).contains("texte libre"), "\(e.genre)") }
        let recu = Partage.plier(envoi.map { .init(genre: $0.genre, charge: Partage.amputer($0.charge)) })
        var invite = Session(aide: acr, debut: t0.addingTimeInterval(60))
        invite.appliquer(recu)
        let a = PliPartage(session: hote), b = PliPartage(session: invite)
        #expect(b.checked == a.checked && b.counters == a.counters && b.nav == a.nav && b.navSeq == a.navSeq)
        #expect(b.events.map(\.id) == a.events.map(\.id) && b.events.map(\.ref) == a.events.map(\.ref))
        #expect(b.startedAt == a.startedAt && invite.debut == hote.debut)
        var base = b; base.sessId = a.sessId
        #expect(Partage.difference(a, base).isEmpty, "\(Partage.difference(a, base))")
        #expect(invite.blocCourant(acr)?.id == hote.blocCourant(acr)?.id)
    }
}

/// Relecture : le serveur ne vérifie que « c'est un nombre ». Un 1e300 reçu ne doit pas arrêter l'app en session.
@Suite("Partage · nombres reçus bornés") struct PartageNombresTests {
    @Test func unNombreDemesureNArreteRien() {
        let ev: [Partage.EvenementFil] = [
            .init(genre: "counter", charge: ["id": "c1", "v": 1e300]),
            .init(genre: "timer_arm", charge: ["id": "t1", "running": true, "elapsedMs": 0, "cycles": -1e300, "anchor": 1]),
            .init(genre: "mark", charge: ["id": "e1", "t": 1, "ref": ["type": "counter", "id": "c1", "v": 1e300]]),
            .init(genre: "mark", charge: ["id": "e2", "t": 1, "ref": ["type": "step", "b": "b1", "i": 1e300]]),
            .init(genre: "nav", charge: ["nav": ["b1"], "navSeq": [1], "cxb": ["1e300": ["id": "b1", "t": 1]]]),
        ]
        var s = Session(aide: Aide.vierge(), debut: .now)
        s.appliquer(Partage.plier(ev))
        #expect(s.compteurs["c1"] == 1_000_000_000)
        #expect(s.minuteurs["t1"]?.cycles == -1_000_000_000)
        #expect(Partage.entier(.nan) == 0 && Partage.entier(.infinity) == 0)
    }
}
