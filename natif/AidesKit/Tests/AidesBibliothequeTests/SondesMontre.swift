import Foundation
import Testing
@testable import AidesBibliotheque
import AidesMoteur
@testable import AidesModele

/// Un geste du poignet qui arrive en retard (la montre était hors de portée) donne le même résultat qu'à l'heure.
@Suite("Gestes de la montre en retard") struct SondesMontre {
    @Test func enRetardCommeALHeure() {
        let t0 = Date(timeIntervalSince1970: 1_800_000_000)
        var a = Aide.vierge()
        a.minuteurs = [Minuteur(id: "b", libelle: "Cycle", nature: .cycle, secondes: 120, boucle: true, aEcheance: "", arret: "RACS", reprise: "Nouvel arrêt"),
                       Minuteur(id: "s", libelle: "Adré", nature: .cycle, secondes: 180, boucle: false, aEcheance: ""),
                       Minuteur(id: "c", libelle: "Chrono", nature: .chronometre, secondes: 0, boucle: false, aEcheance: "")]
        a.compteurs = [Compteur(id: "n", libelle: "Dose", pas: 1, depart: 0, relance: "s")]
        var echecs: [String] = []
        for (quand, retard) in [(30.0, 0.5), (119.5, 1), (119.5, 5), (60, 300), (170, 20), (10, 900)] {
            for id in ["b", "s", "c"] {
                for nom in ["pause", "remettre", "cycleSuivant", "arreterCycle", "compter"] {
                    if id != "b", nom.contains("ycle") { continue }
                    if nom == "compter", id != "s" { continue }
                    // Un cycle simple déjà échu et sonné quand le geste arrive : le geste est périmé, l'alarme reste (voulu).
                    if id == "s", nom != "compter", quand < 180, quand + retard >= 180 { continue }
                    var s = Session(aide: a, debut: t0)
                    for m in a.minuteurs { s.demarrer(m.id, t: t0) }
                    var t = t0; let tg = t0 + quand
                    while t < tg { t = min(tg, t + 0.25); s.avancer(aide: a, t: t) }
                    let vu = s.empreinte(minuteur: id, aide: a)
                    let g: GesteMontre = switch nom {
                    case "pause": .pause(minuteur: id, vu: vu)
                    case "remettre": .remettre(minuteur: id, vu: vu)
                    case "cycleSuivant": .cycleSuivant(minuteur: id, vu: vu)
                    case "arreterCycle": .arreterCycle(minuteur: id, vu: vu)
                    default: .compter(compteur: "n", avant: 0)
                    }
                    var aLHeure = s; let fait = aLHeure.appliquer(g, aide: a, t: tg)
                    let fin = tg + retard
                    var u = tg; while u < fin { u = min(fin, u + 0.25); s.avancer(aide: a, t: u); aLHeure.avancer(aide: a, t: u) }
                    let fait2 = s.appliquer(g, aide: a, t: tg)
                    s.avancer(aide: a, t: fin)
                    func dit(_ s: Session) -> String {
                        let m = s.minuteurs[id]!
                        // Le numéro de cycle n'est rendu que par « Cycle suivant » : ailleurs, un numéro sonné ne revient pas.
                        return "\(m.enMarche) cycles \(nom == "cycleSuivant" ? m.cycles : 0) écoulé \(s.ecoule(id, t: fin)) échu \(s.estEchu(id, aide: a)) dose \(s.compteurs["n"]!)"
                    }
                    if fait != fait2 || dit(s) != dit(aLHeure) {
                        echecs.append("\(nom) \(id) fait à \(quand) s, reçu +\(retard) s : \(fait2) \(dit(s)) ; à l'heure : \(fait) \(dit(aLHeure))")
                    }
                }
            }
        }
        #expect(echecs.isEmpty, "\(echecs.count) — \(echecs.prefix(4).joined(separator: "\n"))")
    }

    /// Une dose comptée au poignet hors de portée, reçue après d'autres gestes : le journal reste dans l'ordre des heures, et
    /// le minuteur que l'équipe a relancé depuis ne revient pas en arrière.
    @Test func uneDoseRecueApresDAutresGestes() {
        let t0 = Date(timeIntervalSince1970: 1_800_000_000)
        var a = Aide.vierge()
        a.minuteurs = [Minuteur(id: "s", libelle: "Adré", nature: .cycle, secondes: 180, boucle: false, aEcheance: "")]
        a.compteurs = [Compteur(id: "n", libelle: "Adrénaline", pas: 1, depart: 0, relance: "s"),
                       Compteur(id: "k", libelle: "Choc", pas: 1, depart: 0, relance: "")]
        var s = Session(aide: a, debut: t0)
        s.incrementer("k", aide: a, t: t0 + 100)
        s.relancer("s", t: t0 + 110)
        s.appliquer(.compter(compteur: "n", avant: 0), aide: a, t: t0 + 40)
        #expect(s.compteurs["n"] == 1)
        #expect(s.journal.map(\.t) == [t0 + 40, t0 + 100])
        #expect(s.derniersReperes(1).first?.ref == .compteur("k"))
        #expect(s.ecoule("s", t: t0 + 120) == 10)
    }
}
