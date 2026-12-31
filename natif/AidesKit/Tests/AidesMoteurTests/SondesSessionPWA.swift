import Foundation
import Testing
import AidesModele
@testable import AidesMoteur

/// La même session jouée par les deux apps (A2084) : `natif/outils/hasard-session.mjs` tire des aides et des gestes au hasard,
/// la PWA les joue avec ses fonctions, ceci les rejoue et compare l'état entier après chaque geste.
@Suite("Sessions au hasard, comparées à la PWA") struct SondesSessionPWA {
    static let fichier = ProcessInfo.processInfo.environment["VECTEURS_SESSION"]
    /// Écarts voulus, déjà décidés : le numéro du cycle gardé par « Remettre » (il nomme les alarmes).
    @Test(.enabled(if: fichier != nil)) func memeEtatApresChaqueGeste() throws {
        let sessions = JSON.lire(try Data(contentsOf: URL(fileURLWithPath: Self.fichier!)))?.tableau ?? []
        #expect(!sessions.isEmpty)
        var faux: [String: Int] = [:], out: [String] = [], etats = 0
        for (k, x) in sessions.enumerated() {
            let aide = Migration.aide(x["aide"]), t0 = Date(timeIntervalSince1970: x["t0"].nombre! / 1000)
            var s = Session(aide: aide, debut: t0), faits: [String] = [], remis = Set<String>()
            pas: for p in x["pas"].tableau! {
                let att = p.tableau![1]
                var t = t0
                if let g = p.tableau![0].tableau {
                    t = t0.addingTimeInterval(g[0].nombre! / 1000)
                    let op = g[1].chaine!, i = Int(g.count > 2 ? g[2].nombre ?? -1 : -1), id = g.count > 2 ? g[2].chaine ?? "" : ""
                    faits.append(op + (g.count > 2 ? id.isEmpty ? "\(i)" : id : ""))
                    s.avancer(aide: aide, t: t)
                    switch op {
                    case "c": s.basculer(i, aide: aide, t: t)
                    case "k": s.continuer(aide: aide, t: t)
                    case "o": s.choisir(i, aide: aide, t: t)
                    case "x": s.ouvrirComplication(id, aide: aide, t: t)
                    case "r": s.reprendre(aide: aide, t: t)
                    case "+": s.incrementer(id, aide: aide, t: t)
                    case "-": s.decrementer(id, aide: aide)
                    case "t": if s.minuteurs[id]!.enMarche { s.pause(id, t: t) } else { if s.estEchu(id, aide: aide) { s.remettre(id) }; s.demarrer(id, t: t) }
                    case "z": s.remettre(id); remis.insert(id)
                    case "v": s.acquitter(id)
                    case "n": s.cycleSuivant(id, t: t)
                    case "h": s.arreterCycle(id, aide: aide, t: t)
                    case "H": s.reprendreCycle(id, aide: aide, t: t)
                    case "e": let c = s.journal.filter { if case .compteur = $0.ref { true } else { false } }; if c.indices.contains(i) { s.annuler(c[i].id, aide: aide, t: t) }
                    default: break
                    }
                }
                etats += 1
                let r = Self.etat(s, aide, t)
                for cle in att.objet!.keys.sorted() {
                    var a = r[cle] ?? .null, b = att[cle]
                    if cle == "tm" { a = Self.sansCycles(a, remis); b = Self.sansCycles(b, remis) }
                    if a != b {
                        faux[cle, default: 0] += 1
                        if faux[cle]! <= 6 { out.append("[\(k)] \(cle) après \(faits.suffix(14).joined(separator: " "))\n   natif \(Self.t(a))\n   PWA   \(Self.t(b))") }
                        break pas
                    }
                }
            }
        }
        let bilan = "\(sessions.count) sessions, \(etats) états · " + (faux.isEmpty ? "aucun écart" : faux.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" }.joined(separator: " · "))
        try ([bilan] + out).joined(separator: "\n").write(toFile: Self.fichier! + ".ecarts.txt", atomically: true, encoding: .utf8)
        #expect(faux.isEmpty, "\(bilan)")
    }

    static func t(_ j: JSON) -> String { String(decoding: (try? JSONEncoder().encode(j)) ?? Data(), as: UTF8.self) }
    static func sansCycles(_ j: JSON, _ remis: Set<String>) -> JSON {
        .object((j.objet ?? [:]).reduce(into: [:]) { o, kv in var v = kv.value.tableau!; if remis.contains(kv.key) { v[4] = .null }; o[kv.key] = .array(v) })
    }
    static func n(_ x: Int) -> JSON { .number(Double(x)) }
    static func n(_ x: Bool) -> JSON { .number(x ? 1 : 0) }
    static func ms(_ x: Double) -> JSON { .number(x.rounded()) }

    static func etat(_ s: Session, _ aide: Aide, _ t: Date) -> [String: JSON] {
        let p = s.passageCourant!, b = aide.bloc(p.bloc)!, its = b.nature == .decision ? [] : aide.items(du: b)
        var tm: [String: JSON] = [:]
        for d in aide.minuteurs {
            let m = s.minuteurs[d.id]!
            tm[d.id] = .array([n(m.enMarche), ms(m.ecouleMs + (m.depuis.map { t.timeIntervalSince($0) * 1000 } ?? 0)), n(s.estEchu(d.id, aide: aide)), n(m.vu), n(d.boucle ? m.cycles : 0),
                               n(s.cycleArrete(d.id, aide: aide)), .null])
        }
        let sd = s.etapesFaites(aide), vn = s.attendu(aide: aide), jl = s.jalonsAtteints(aide)
        return [
            "nav": .array(s.chemin.map { .string("\($0.bloc)#\($0.visite)") }), "ck": .array(s.coches.sorted().map { .string($0) }),
            "cn": .object(s.compteurs.mapValues { n($0) }), "tm": .object(tm),
            "mo": .array(its.indices.map { i in
                guard let m = s.moment(i, aide: aide) else { return .null }
                return .array([.string(MomentTests.st[m.etat]!), m.pourquoi.map { .string($0.rawValue) } ?? .null, n(m.retient), n(m.premier)])
            }),
            "sd": .array([n(sd.faites), n(sd.total)]), "vn": .array([n(vn.total), n(vn.faites)]),
            "pb": .array(s.reperes(aide).map { .array([.string($0.id), .string($0.nom), .string($0.corps), .string($0.etat == .fait ? "fait" : $0.etat == .aFaire ? "à faire" : "à préparer")]) }),
            "nx": .array(s.auProchainPassage(aide).map { .string($0.faire) }),
            "ev": .array(aide.compteurs.map { c in n(s.journal.filter { $0.annuleLe == nil && $0.ref == .compteur(c.id) }.count) }),
            "jl": .array(b.jalons.map { n(jl.contains($0)) }),
            "gt": .array(aide.compteurs.map { c in s.etatGeste(c.id, aide: aide).map { .array([n($0.pret), .string($0.mot)]) } ?? .null }),
            "cb": s.ancres[p.visite].map { .string($0) } ?? .null,
        ]
    }
}
