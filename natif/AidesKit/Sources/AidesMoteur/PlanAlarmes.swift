import Foundation
import AidesModele

/// LE PLAN DES ALARMES D'ARRIÈRE-PLAN (A2036) : ce que l'app confie au système quand elle n'est pas à l'écran, calculé
/// ici, sans état, pour être éprouvé.
///
/// POURQUOI ICI (essai sur iPhone, minuteur vital en boucle) : l'app posait huit échéances au plus par minuteur — après
/// huit cycles sans retour dans l'app (16 min d'un cycle RCP de 2 min), plus rien ne sonnait, ni alarme ni notification,
/// et rien ne le disait. Le plan couvre désormais une durée (`visee`, une heure), toutes sessions confondues, les
/// échéances les plus proches d'abord ; ce que le système ne garde pas (64 notifications par app, une limite d'alarmes
/// qu'Apple ne chiffre pas) est dit : la dernière échéance couverte d'un cycle porte « Dernière alarme programmée :
/// rouvrez l'app », et `assureJusqua` donne l'heure à afficher quand la durée visée n'est pas couverte.
///
/// Chaque échéance a une identité stable — session, minuteur, NUMÉRO DE CYCLE — : d'un calcul à l'autre, la même
/// échéance garde la même clé, et une relance (même numéro, autre heure) se repose sous la même clé.
public enum PlanAlarmes {
    /// La durée que les alarmes doivent couvrir sans retour dans l'app.
    public static let visee: TimeInterval = 3600
    /// Au-delà, rien n'est calculé (un cycle d'une seconde ne fait pas une liste sans fin).
    public static let horizon: TimeInterval = 3 * 3600
    /// Le système garde 64 notifications par app ; une marge de quatre.
    public static let maxNotifications = 60
    /// Le plafond que l'app se donne pour les alarmes du système (la limite d'Apple n'est pas écrite : un refus
    /// `maximumLimitReached` la fait connaître, `plan(vitalesMax:)` la reprend).
    public static let maxVitales = 60
    /// L'heure assurée ne se dit à l'écran que proche : plus tôt, l'app ouverte la repousse à chaque cycle, et l'avis
    /// permanent se lisait « l'app a été fermée » (retour d'essai du 31/12).
    public static let bientot: TimeInterval = 5 * 60
    public static func aDire(_ fin: Date?, t: Date) -> Date? { fin.flatMap { $0.timeIntervalSince(t) < bientot ? $0 : nil } }
    /// A2126 : une notification posée dont l'heure est là (à la seconde près, ou passée depuis peu sans être encore affichée) n'est
    /// plus dans le plan, mais elle n'est pas à retirer : app réveillée à cet instant, on l'annulait juste avant qu'elle paraisse.
    public static func part(_ date: Date, t: Date) -> Bool { let d = date.timeIntervalSince(t); return d <= 1 && d > -10 }
    /// A2144 : une session de la montre que personne n'a ouverte depuis trois heures ne prévient plus ; jamais ouverte depuis que la
    /// montre pose ses notifications, non plus (une aide d'exemple laissée en cours ne se met pas à vibrer après la mise à jour).
    public static let oubli: TimeInterval = 3 * 3600
    public static func suivie(vue: Date?, t: Date) -> Bool { vue.map { t.timeIntervalSince($0) < oubli } ?? false }
    /// A2150 : poignet baissé, watchOS attend la réponse de l'iPhone avant de montrer une notification de l'app de la montre, 13 à 14 s
    /// (mesuré, et rapporté sur de vraies montres). Posée 15 s plus tôt, elle arrive un peu avant l'heure, jamais derrière cette
    /// attente ; son titre porte donc l'heure exacte.
    public static let avanceMontre: TimeInterval = 15
    public static func heureExacte(_ d: Date, fuseau: TimeZone = .current) -> String {
        var c = Calendar(identifier: .gregorian); c.timeZone = fuseau
        let h = c.dateComponents([.hour, .minute, .second], from: d)
        func deux(_ n: Int?) -> String { n.map { $0 < 10 ? "0\($0)" : "\($0)" } ?? "00" }
        return "\(h.hour ?? 0):\(deux(h.minute)):\(deux(h.second))"
    }
    public static let motDerniere = "Dernière alarme programmée : rouvrez l’app"

    public struct Echeance: Hashable, Sendable {
        public let session: String
        public let aide: String
        public let minuteur: String
        public let cycle: Int
        public let date: Date
        public let vital: Bool
        public let boucle: Bool
        /// « Fin du minuteur », ou l'action écrite par l'auteur (`motEcheance`).
        public let mot: String
        public let nom: String
        public let aideTitre: String
        public let exercice: Bool
        /// Le signal d'avant (secondes), seulement s'il a sa place dans ce cycle.
        public let avant: Int?
        public var cle: String { "\(session)|\(minuteur)|\(cycle)" }
        public var groupe: String { "\(session)|\(minuteur)" }

        /// Le titre d'une alarme du système.
        public func titreAlarme(derniere: Bool) -> String {
            derniere ? Self.derniere(nom) : (mot == "Fin du minuteur" ? nom : mot) + " — " + aideTitre
        }
        static func derniere(_ nom: String) -> String { PlanAlarmes.motDerniere + " (" + nom + ")" }
    }

    /// Les échéances des minuteurs de cycle en marche, dans l'ordre des heures, jusqu'à `horizon`.
    public static func echeances(_ vives: [(Session, Aide)], t: Date, horizon h: TimeInterval = horizon) -> [Echeance] {
        var out: [Echeance] = []
        for (s, aide) in vives {
            for m in aide.minuteurs where m.nature == .cycle && m.secondes > 0 {
                guard let e = s.minuteurs[m.id], e.enMarche, let r = s.restant(m.id, aide: aide, t: t) else { continue }
                let nom = m.court ?? Libelle.parties(m.libelle).nom
                let mot = m.aEcheance.isEmpty ? "Fin du minuteur" : Conduite.motEcheance(m)
                let avant = m.signalAvant.flatMap { m.secondes > $0 ? $0 : nil }
                var k = 0
                while k < 400 {
                    let dans = r + Double(k * m.secondes)
                    if k > 0 && dans > h { break }
                    // Une échéance qui tombe maintenant : l'horloge de l'app la sonne, le système n'y peut plus rien.
                    if dans > 0.5 {
                        out.append(Echeance(session: s.id, aide: aide.id, minuteur: m.id, cycle: e.cycles + k,
                                            date: t.addingTimeInterval(dans), vital: m.vital, boucle: m.boucle, mot: mot, nom: nom,
                                            aideTitre: aide.titre, exercice: s.exercice, avant: avant))
                    }
                    if !m.boucle { break }
                    k += 1
                }
            }
        }
        return out.sorted { $0.date != $1.date ? $0.date < $1.date : $0.cle < $1.cle }
    }

    public struct Notification: Hashable, Sendable {
        public let id: String
        /// Quand la poser ; déjà passée quand il reste moins que l'avance.
        public let date: Date
        /// L'heure de l'échéance elle-même (ou du signal).
        public let due: Date
        public let titre: String
        public let corps: String
    }

    public struct Plan: Sendable {
        /// À confier au système (minuteurs vitaux), dans l'ordre des heures.
        public var vitales: [Echeance] = []
        /// Les clés des échéances qui portent « Dernière alarme programmée ».
        public var dernieres: Set<String> = []
        public var notifications: [Notification] = []
        /// Les clés couvertes (alarme ou notification) : l'horloge de l'app ne les sonne pas une seconde fois.
        public var couvertes: Set<String> = []
        /// L'heure jusqu'à laquelle tout sonne, quand la durée visée n'est pas couverte ; `nil` sinon.
        public var assureJusqua: Date?
    }

    /// Répartit les échéances : les vitales aux alarmes du système (au plus `vitalesMax`, si elles sont autorisées), le
    /// reste aux notifications, dans l'ordre des heures, toutes sessions confondues. Un signal d'avant n'est posé que si son
    /// échéance l'est aussi ; quand la place manque, l'échéance passe avant le signal.
    /// `parAlarme` : les clés déjà confiées au système (ce qui a réellement été posé) ; donné, il remplace le calcul des
    /// vitales — les notifications couvrent alors exactement le reste.
    /// `avance` : les secondes dont une échéance est annoncée en avance, son heure exacte écrite dans l'alerte (la montre, A2150).
    /// `signal` : poser aussi « … bientôt » avant l'échéance (jamais sur la montre, A2144).
    public static func plan(_ e: [Echeance], t: Date, vitalesOk: Bool = true, vitalesMax: Int = maxVitales,
                            parAlarme deja: Set<String>? = nil, notificationsMax: Int = maxNotifications,
                            signal: Bool = true, avance: TimeInterval = 0) -> Plan {
        var p = Plan()
        let triees = e.sorted { $0.date != $1.date ? $0.date < $1.date : $0.cle < $1.cle }
        if let deja { p.vitales = triees.filter { deja.contains($0.cle) } }
        else if vitalesOk { p.vitales = Array(triees.filter(\.vital).prefix(max(0, vitalesMax))) }
        let parAlarme = Set(p.vitales.map(\.cle))
        p.couvertes = parAlarme
        var place = max(0, notificationsMax)
        var principales: [Echeance] = []
        var avants: [Echeance] = []
        var avecAvant = signal
        for x in triees {
            let principale = !parAlarme.contains(x.cle)
            let avant = avecAvant && x.avant.map { x.date.timeIntervalSince(t) - Double($0) > 1 } == true
            let besoin = (principale ? 1 : 0) + (avant ? 1 : 0)
            if besoin == 0 { continue }
            if place >= besoin {
                if principale { principales.append(x); p.couvertes.insert(x.cle) }
                if avant { avants.append(x) }
                place -= besoin
            } else if principale && place >= 1 {
                principales.append(x); p.couvertes.insert(x.cle); place -= 1
                avecAvant = false
            } else {
                // Plus de place pour une échéance : les suivantes ne seront pas couvertes (ni leur signal).
                avecAvant = false
                if principale { break }
            }
        }
        // La dernière échéance couverte de chaque minuteur, quand d'autres suivent sans l'être (un cycle qui boucle en a
        // toujours d'autres, au-delà de l'horizon).
        var parGroupe: [String: [Echeance]] = [:]
        for x in triees { parGroupe[x.groupe, default: []].append(x) }
        var premierTrou: Date?
        // Un minuteur VITAL, alarmes en jeu : seules les alarmes du système passent le silencieux ; les notifications qui
        // suivent ne comptent pas comme couverture. Sa dernière ALARME porte le mot (sa dernière notification aussi),
        // et l'heure assurée s'arrête à elle.
        let alarmesEnJeu = vitalesOk || deja != nil
        for (_, l) in parGroupe {
            let couv = l.filter { p.couvertes.contains($0.cle) }
            let trou = l.first { !p.couvertes.contains($0.cle) }
            if let d = couv.last, trou != nil || d.boucle { p.dernieres.insert(d.cle) }
            var trouFort = trou
            if alarmesEnJeu, l.first?.vital == true {
                let parA = l.filter { parAlarme.contains($0.cle) }
                if let d = parA.last, d.cle != l.last?.cle || d.boucle { p.dernieres.insert(d.cle) }
                trouFort = l.first { !parAlarme.contains($0.cle) }
            }
            if let trouFort, trouFort.date.timeIntervalSince(t) <= visee { premierTrou = min(premierTrou ?? trouFort.date, trouFort.date) }
        }
        if let premierTrou {
            // L'heure de la dernière échéance réellement assurée avant le premier trou (une notification ne l'assure pas
            // pour un minuteur vital, alarmes en jeu).
            let assuree: (Echeance) -> Bool = { x in
                alarmesEnJeu && x.vital ? parAlarme.contains(x.cle) : p.couvertes.contains(x.cle)
            }
            p.assureJusqua = triees.last { assuree($0) && $0.date < premierTrou }?.date ?? t
        }
        for x in principales {
            let der = p.dernieres.contains(x.cle)
            let base = "\(x.nom) — \(x.aideTitre)" + (x.exercice ? "\u{00A0}· exercice" : "")
            let mot = avance > 0 ? "\(x.mot) à\u{00A0}\(heureExacte(x.date))" : x.mot
            p.notifications.append(Notification(id: "ac|" + x.cle, date: x.date.addingTimeInterval(-avance), due: x.date,
                                                titre: der ? motDerniere : mot,
                                                corps: der ? mot + "\u{00A0}· " + base : base))
        }
        for x in avants {
            guard let a = x.avant else { continue }
            p.notifications.append(Notification(id: "ac|" + x.cle + "|avant", date: x.date.addingTimeInterval(-Double(a)),
                                                due: x.date.addingTimeInterval(-Double(a)),
                                                // Sans durée (A2069) : écrite d'avance, elle restait « dans 10 s » à côté d'une carte à 0:01.
                                                titre: "\(x.mot) bientôt", corps: x.nom))
        }
        p.notifications.sort { $0.date != $1.date ? $0.date < $1.date : $0.id < $1.id }
        return p
    }
}
