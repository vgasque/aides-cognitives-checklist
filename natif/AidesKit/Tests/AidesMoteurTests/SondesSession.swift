import Foundation
import Testing
@testable import AidesMoteur
@testable import AidesModele

/// Un hasard rejouable (SplitMix64) : un échec se retrouve à la même graine.
struct GraineM: RandomNumberGenerator {
    var e: UInt64
    mutating func next() -> UInt64 {
        e &+= 0x9E37_79B9_7F4A_7C15
        var z = e
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

/// Une aide au hasard : blocs, décisions, boucles, complications, minuteurs, compteurs, étapes liées.
func aideAuHasard(_ g: inout GraineM) -> Aide {
    if Int.random(in: 0..<4, using: &g) == 0, let a = Exemples.aides().randomElement(using: &g) { return a }
    var a = Aide.vierge(); a.commun.titre = "Hasard"
    a.minuteurs = (0..<Int.random(in: 1...4, using: &g)).map { k in
        var m = Minuteur(id: "t\(k)", libelle: "M\(k)", nature: Int.random(in: 0..<5, using: &g) == 0 ? .chronometre : .cycle,
                         secondes: [30, 45, 120, 180].randomElement(using: &g)!, boucle: Bool.random(using: &g), aEcheance: "")
        if m.nature == .chronometre { m.secondes = 0; m.boucle = false }
        if m.boucle, Bool.random(using: &g) { m.arret = "RACS"; m.reprise = "Nouvel arrêt" }
        if Bool.random(using: &g) { m.signalAvant = 10 }
        return m
    }
    a.compteurs = (0..<Int.random(in: 1...3, using: &g)).map { k in
        Compteur(id: "n\(k)", libelle: "C\(k)", pas: Int.random(in: 1...2, using: &g), depart: Int.random(in: 0...1, using: &g),
                 relance: Bool.random(using: &g) ? "t\(Int.random(in: 0..<a.minuteurs.count, using: &g))" : "")
    }
    let nb = Int.random(in: 3...7, using: &g)
    a.items = []; a.blocs = []
    for k in 0..<nb {
        let dec = k > 0 && Int.random(in: 0..<4, using: &g) == 0
        var b = Bloc(id: "b\(k)", nature: dec ? .decision : .faire, titre: "Bloc \(k)")
        if dec { b.options = (0..<2).map { Option(libelle: "o\($0)", cible: "b\(Int.random(in: 0..<nb, using: &g))") } }
        else {
            if k < nb - 1 { b.suivant = "b\(Int.random(in: 0..<4, using: &g) == 0 ? Int.random(in: 0..<nb, using: &g) : k + 1)" }
            if Int.random(in: 0..<4, using: &g) == 0 { b.minuteur = a.minuteurs.randomElement(using: &g)!.id }
            for j in 0..<Int.random(in: 1...4, using: &g) {
                var it = Item(id: "i\(k)_\(j)", faire: "Étape \(k).\(j)")
                switch Int.random(in: 0..<5, using: &g) {
                case 0: it.lance = a.minuteurs.randomElement(using: &g)!.id
                case 1, 2: it.compte = a.compteurs.randomElement(using: &g)!.id
                default: break
                }
                a.items.append(it); b.items!.append(it.id)
            }
        }
        a.blocs.append(b)
    }
    a.depart = "b0"
    a.excursions = [Excursion(libelle: "X", cible: "b\(nb - 1)")]
    for i in a.minuteurs.indices where a.minuteurs[i].arret != nil && Bool.random(using: &g) { a.minuteurs[i].arretVers = "b\(Int.random(in: 0..<nb, using: &g))" }
    return a
}

/// Un geste de l'équipe, tiré au hasard, rejouable sur une copie de la session.
enum GesteH {
    case basculer(Int), continuer, choisir(Int), cx, reprendre, plus(Int), moins(Int), go(Int), pause(Int), raz(Int), relancer(Int), vu(Int)
    case annuler(Int), horodater, arret(Int), reprise(Int), suivant(Int), aller(Int), noter(Int), constater(Int), ecart(Int), fin
    static func tirer(_ g: inout GraineM) -> GesteH {
        let k = Int.random(in: 0..<8, using: &g)
        switch Int.random(in: 0..<30, using: &g) {
        case 0...7: return .basculer(k % 4)
        case 8, 9: return .continuer
        case 10, 11: return .choisir(k % 2)
        case 12: return .cx
        case 13: return .reprendre
        case 14, 15: return .plus(k)
        case 16: return .moins(k)
        case 17: return .go(k)
        case 18: return .pause(k)
        case 19: return .raz(k)
        case 20: return .relancer(k)
        case 21: return .vu(k)
        case 22, 23: return .annuler(k)
        case 24: return .horodater
        case 25: return .arret(k)
        case 26: return .reprise(k)
        case 27: return .suivant(k)
        case 28: return .aller(k)
        default: return [.noter(k), .constater(k % 4), .ecart(k % 4), .fin].randomElement(using: &g)!
        }
    }
    func jouer(_ s: inout Session, _ a: Aide, _ t: Date) {
        func m(_ k: Int) -> String { a.minuteurs[k % a.minuteurs.count].id }
        func c(_ k: Int) -> String { a.compteurs[k % a.compteurs.count].id }
        switch self {
        case .basculer(let i): s.basculer(i, aide: a, t: t)
        case .continuer: s.continuer(aide: a, t: t)
        case .choisir(let i): s.choisir(i, aide: a, t: t)
        case .cx: if let x = a.excursions.first { s.ouvrirComplication(x.cible, aide: a, t: t) }
        case .reprendre: s.reprendre(aide: a, t: t)
        case .plus(let k): s.incrementer(c(k), aide: a, t: t)
        case .moins(let k): s.decrementer(c(k), aide: a)
        case .go(let k): if s.estEchu(m(k), aide: a) { s.remettre(m(k)) }; s.demarrer(m(k), t: t)   // comme les écrans
        case .pause(let k): s.pause(m(k), t: t)
        case .raz(let k): s.remettre(m(k))
        case .relancer(let k): s.relancer(m(k), t: t)
        case .vu(let k): if s.estEchu(m(k), aide: a) { s.acquitter(m(k)) }
        case .annuler(let k): if !s.journal.isEmpty { s.annuler(s.journal[s.journal.count - 1 - k % s.journal.count].id, aide: a, t: t) }
        case .horodater: s.horodater(t: t)
        case .arret(let k): if s.minuteurs[m(k)]?.enMarche == true { s.arreterCycle(m(k), aide: a, t: t) }
        case .reprise(let k): if s.cycleArrete(m(k), aide: a) { s.reprendreCycle(m(k), aide: a, t: t) }
        case .suivant(let k): if s.minuteurs[m(k)]?.enMarche == true { s.cycleSuivant(m(k), t: t) }
        case .aller(let k): s.allerA(a.blocs[k % a.blocs.count].id, aide: a, t: t)
        case .noter(let k): s.noterGeste(c(k), aide: a, t: t)
        case .constater(let i): s.constater(i, aide: a, t: t)
        case .ecart(let i): s.signalerEcart(i, aide: a, t: t)
        case .fin: s.terminerAlgorithme(aide: a, t: t)
        }
    }
}

/// Ce que deux copies d'une même session ont en commun, identités de repères mises à part.
func resume(_ s: Session, _ a: Aide, _ t: Date) -> [String] {
    var r = ["chemin \(s.chemin.map { "\($0.visite):\($0.bloc)" })", "coches \(s.coches.sorted())", "retours \(s.retours)", "fin \(s.algorithmeTermine)",
             "ancres \(s.ancres.sorted { $0.key < $1.key })", "verif \(s.verifiees.keys.sorted()) \(s.ecarts.keys.sorted())",
             "journal \(s.journal.map { "\($0.t.timeIntervalSince1970) \($0.ref) \($0.annuleLe != nil) \($0.valeur ?? -1)" })"]
    for c in a.compteurs { r.append("compteur \(c.id) \(s.compteurs[c.id] ?? -1)") }
    for m in a.minuteurs {
        let e = s.minuteurs[m.id]!
        r.append("minuteur \(m.id) \(e.enMarche) \(e.cycles) \((s.ecoule(m.id, t: t) * 1000).rounded()) \(s.estEchu(m.id, aide: a)) \(e.vu) \(e.arreteDepuis.map { ($0.timeIntervalSince1970 * 10).rounded() } ?? 0)")
    }
    return r
}

@Suite("Session au hasard") struct SondesSession {
    let t0 = Date(timeIntervalSince1970: 1_800_000_000)

    /// Une session gardée puis relue continue exactement comme celle qui n'a jamais quitté l'écran.
    @Test func relueElleContinuePareil() throws {
        var echecs: [String] = []
        for n in 0..<400 {
            var g = GraineM(e: UInt64(n)); let a = aideAuHasard(&g)
            var s = Session(aide: a, debut: t0), r = s, t = t0
            for k in 0..<60 {
                t += Double(Int.random(in: 1...160, using: &g)) / 4
                s.avancer(aide: a, t: t); r.avancer(aide: a, t: t)
                let ge = GesteH.tirer(&g)
                ge.jouer(&s, a, t); ge.jouer(&r, a, t)
                r = try JSONDecoder().decode(Session.self, from: JSONEncoder().encode(r))
                let x = resume(s, a, t), y = resume(r, a, t)
                if x != y { echecs.append("graine \(n) pas \(k) \(ge) : \(zip(x, y).filter { $0 != $1 }.first!)"); break }
            }
        }
        #expect(echecs.isEmpty, "\(echecs.count) — \(echecs.prefix(3).joined(separator: "\n"))")
    }

    /// Le compte dit toujours le nombre de gestes vivants du journal (sans « − » : la correction n'a pas de repère).
    @Test func leCompteEstCeluiDuJournal() {
        var echecs: [String] = []
        for n in 0..<600 {
            var g = GraineM(e: UInt64(n) &+ 10_000); let a = aideAuHasard(&g)
            var s = Session(aide: a, debut: t0), t = t0, trace: [String] = []
            for _ in 0..<80 {
                t += Double(Int.random(in: 1...120, using: &g)) / 4; s.avancer(aide: a, t: t)
                let ge = GesteH.tirer(&g); if case .moins = ge { continue }
                ge.jouer(&s, a, t); trace.append("\(ge)")
                for c in a.compteurs {
                    let vivants = s.journal.filter { $0.annuleLe == nil && $0.ref == .compteur(c.id) }.count
                    if s.compteurs[c.id] != c.depart + vivants * c.pas {
                        echecs.append("graine \(n) \(c.id) : \(s.compteurs[c.id]!) affiché, \(vivants) gestes × \(c.pas) — \(trace.suffix(6))"); break
                    }
                }
            }
        }
        #expect(echecs.isEmpty, "\(echecs.count) — \(echecs.prefix(3).joined(separator: "\n"))")
    }

    /// Cocher puis décocher aussitôt, ou retirer puis rétablir un repère, rend l'état d'avant.
    @Test func defaireRendLEtatDAvant() {
        var decoche: [String] = [], retire: [String] = []
        for n in 0..<800 {
            var g = GraineM(e: UInt64(n) &+ 20_000); let a = aideAuHasard(&g)
            var s = Session(aide: a, debut: t0), t = t0
            for _ in 0..<Int.random(in: 5...50, using: &g) {
                t += Double(Int.random(in: 1...120, using: &g)) / 4; s.avancer(aide: a, t: t); GesteH.tirer(&g).jouer(&s, a, t)
            }
            t += 5; s.avancer(aide: a, t: t)
            func etat(_ s: Session) -> [String] { resume(s, a, t).filter { !$0.hasPrefix("journal") } }
            for i in 0..<4 where !s.estCochee(i) {
                var x = s; guard x.basculer(i, aide: a, t: t) else { continue }
                x.basculer(i, aide: a, t: t)
                if etat(x) != etat(s) { decoche.append("graine \(n) étape \(i) : \(zip(etat(s), etat(x)).filter { $0 != $1 }.first!)") }
            }
            for e in s.journal.suffix(4) where e.annuleLe == nil && s.compteurs.values.allSatisfy({ $0 > 1 }) {
                guard case .compteur = e.ref else { continue }
                var x = s; x.annuler(e.id, aide: a, t: t)
                let y = x; x.annuler(e.id, aide: a, t: t); x.annuler(e.id, aide: a, t: t)
                if etat(x) != etat(y) { retire.append("graine \(n) : \(zip(etat(y), etat(x)).filter { $0 != $1 }.first!)") }
            }
        }
        #expect(decoche.isEmpty, "\(decoche.count) — \(decoche.prefix(3).joined(separator: "\n"))")
        #expect(retire.isEmpty, "\(retire.count) — \(retire.prefix(3).joined(separator: "\n"))")
    }

    /// L'app suspendue puis rouverte dit la même chose que celle qui n'a pas dormi : mêmes cycles, même temps, même échéance.
    @Test func uneAppSuspendueRattrape() {
        var echecs: [String] = []
        for n in 0..<300 {
            var g = GraineM(e: UInt64(n) &+ 30_000); let a = aideAuHasard(&g)
            var s = Session(aide: a, debut: t0), t = t0
            for _ in 0..<20 { t += Double(Int.random(in: 1...80, using: &g)) / 4; s.avancer(aide: a, t: t); GesteH.tirer(&g).jouer(&s, a, t) }
            t += 0.25; s.avancer(aide: a, t: t)   // l'horloge a battu une fois (toutes les 0,25 s) avant la mise en veille
            var dort = s; let fin = t + Double(Int.random(in: 4...8000, using: &g)) / 4
            while t < fin { t = min(fin, t + 0.25); s.avancer(aide: a, t: t) }
            dort.avancer(aide: a, t: fin)
            let x = resume(s, a, fin), y = resume(dort, a, fin)
            if x != y { echecs.append("graine \(n) : \(zip(x, y).filter { $0 != $1 }.first!)") }
            for m in a.minuteurs where s.minuteurs[m.id]!.debuts?.map(\.n) != dort.minuteurs[m.id]!.debuts?.map(\.n) {
                echecs.append("graine \(n) débuts \(m.id) \(s.minuteurs[m.id]!.debuts?.count ?? 0) / \(dort.minuteurs[m.id]!.debuts?.count ?? 0)")
            }
        }
        #expect(echecs.isEmpty, "\(echecs.count) — \(echecs.prefix(3).joined(separator: "\n"))")
    }

    /// Toute échéance qui sonnera vraiment dans l'heure est au plan, à la bonne seconde, sous la même clé ; aucune en trop.
    @Test func lePlanSonneJuste() {
        var echecs: [String] = []
        for n in 0..<300 {
            var g = GraineM(e: UInt64(n) &+ 40_000); let a = aideAuHasard(&g)
            var s = Session(aide: a, debut: t0), t = t0
            for _ in 0..<25 { t += Double(Int.random(in: 1...80, using: &g)) / 4; s.avancer(aide: a, t: t); GesteH.tirer(&g).jouer(&s, a, t) }
            let e = PlanAlarmes.echeances([(s, a)], t: t), p = PlanAlarmes.plan(e, t: t, vitalesOk: false)
            let assure = p.assureJusqua ?? t + PlanAlarmes.visee
            var vrais: [String: Date] = [:], u = t
            while u < t + 600 {
                u += 0.25; let av = s.minuteurs.mapValues(\.cycles)
                for id in s.avancer(aide: a, t: u) { vrais["\(s.id)|\(id)|\(av[id]!)"] = u }
            }
            let prevus = Dictionary(uniqueKeysWithValues: e.filter { $0.date <= t + 600 }.map { ($0.cle, $0.date) })
            for (k, d) in vrais where d <= assure && d.timeIntervalSince(t) > 1 {
                if prevus[k].map({ abs($0.timeIntervalSince(d)) > 0.5 }) ?? true || !p.couvertes.contains(k) {
                    echecs.append("graine \(n) \(k) sonne à +\(d.timeIntervalSince(t)), plan \(prevus[k]?.timeIntervalSince(t) ?? -1), couverte \(p.couvertes.contains(k))")
                }
            }
            for (k, d) in prevus where d < t + 599 && vrais[k] == nil { echecs.append("graine \(n) \(k) au plan à +\(d.timeIntervalSince(t)), ne sonne pas") }
        }
        #expect(echecs.isEmpty, "\(echecs.count) — \(echecs.prefix(4).joined(separator: "\n"))")
    }

    /// L'historique au format de la PWA rend la session entière.
    @Test func lHistoriqueRendLaSession() throws {
        var echecs: [String] = []
        for n in 0..<400 {
            var g = GraineM(e: UInt64(n) &+ 50_000); let a = aideAuHasard(&g)
            var s = Session(aide: a, nom: "Garde", debut: t0), t = t0
            for _ in 0..<60 { t += Double(Int.random(in: 1...80, using: &g)) / 4; s.avancer(aide: a, t: t); GesteH.tirer(&g).jouer(&s, a, t) }
            t += 1; s.avancer(aide: a, t: t); s.terminer(t: t)
            guard let r = Session(enregistrementPWA: s.enregistrementPWA(t: t)) else { echecs.append("graine \(n) illisible"); continue }
            let ca = CompteRendu(session: s, aide: a, maintenant: t), cb = CompteRendu(session: r, aide: a, maintenant: t)
            if ca != cb {
                let d = zip(Mirror(reflecting: ca).children, Mirror(reflecting: cb).children).first { "\($0.value)" != "\($1.value)" }
                echecs.append("graine \(n) \(d?.0.label ?? "?") : \("\(d!.0.value)".suffix(300)) ≠ \("\(d!.1.value)".suffix(300))")
            }
        }
        #expect(echecs.isEmpty, "\(echecs.count) — \(echecs.prefix(2).joined(separator: "\n"))")
    }

    /// Au poignet, chaque échéance se sent une fois, et une seule, quels que soient les gestes faits entre deux battements.
    @Test func lePoignetSentChaqueEcheanceUneFois() {
        var echecs: [String] = []
        for n in 0..<400 {
            var g = GraineM(e: UInt64(n) &+ 60_000); let a = aideAuHasard(&g)
            var s = Session(aide: a, debut: t0), t = t0, ech = Echeancier(), dernier = ""
            _ = ech.battre(avant: s, apres: s, aide: a, t: t)
            for _ in 0..<1600 {
                t += 0.5; let avant = s
                let vrais = s.avancer(aide: a, t: t).sorted()
                let sentis = ech.battre(avant: avant, apres: s, aide: a, t: t).echeances.map(\.minuteur).sorted()
                if vrais != sentis { echecs.append("graine \(n) à +\(t.timeIntervalSince(t0)) : échus \(vrais), sentis \(sentis), après \(dernier)"); break }
                dernier = ""
                if Int.random(in: 0..<30, using: &g) == 0 { let ge = GesteH.tirer(&g)
                    // « Cycle suivant » touché dans la demi-seconde de l'échéance : le même instant pour l'équipe, sentie ou non.
                    if case .suivant = ge, a.minuteurs.contains(where: { (s.restant($0.id, aide: a, t: t) ?? 9) < 1 }) { continue }
                    ge.jouer(&s, a, t + 0.1); dernier = "\(ge)" }
            }
        }
        #expect(echecs.isEmpty, "\(echecs.count) — \(echecs.prefix(5).joined(separator: "\n"))")
    }
}
