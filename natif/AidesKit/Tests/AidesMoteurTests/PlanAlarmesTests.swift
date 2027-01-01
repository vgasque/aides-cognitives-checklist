import Foundation
import Testing
@testable import AidesMoteur
import AidesModele

/// A2036 : le plan des alarmes d'arrière-plan couvre une heure, toutes sessions confondues, et dit quand il ne le peut pas.
@Suite("Plan des alarmes")
struct PlanAlarmesTests {
    let t0 = Date(timeIntervalSince1970: 1_800_000_000)

    /// Une aide à un cycle RCP de 2 min qui boucle, signal d'avant de 10 s.
    func aide(vital: Bool = true, avant: Int? = 10, boucle: Bool = true, secondes: Int = 120) -> (Aide, String) {
        var a = Aide.vierge(); a.commun.titre = "ACR"
        let id = a.ajouterMinuteur(.cycle, secondes: secondes, libelle: "Cycle RCP")
        let i = a.minuteurs.firstIndex { $0.id == id }!
        a.minuteurs[i].boucle = boucle; a.minuteurs[i].vital = vital; a.minuteurs[i].signalAvant = avant
        return (a, id)
    }
    func session(_ a: Aide, _ m: String, t: Date) -> Session {
        var s = Session(aide: a, debut: t); s.demarrer(m, t: t); return s
    }

    /// A2126 : app réveillée à l'instant de l'échéance, sa notification est hors du plan mais ne se retire pas.
    @Test func uneNotificationQuiPartNeSeRetirePas() {
        let (a, m) = aide(vital: false, avant: nil, boucle: false)
        let s = session(a, m, t: t0), fin = t0 + 120
        for t in [fin - 0.4, fin, fin + 0.3] {
            #expect(PlanAlarmes.plan(PlanAlarmes.echeances([(s, a)], t: t), t: t, parAlarme: []).notifications.isEmpty)
            #expect(PlanAlarmes.part(fin, t: t))
        }
        // Un minuteur arrêté bien avant la fin : sa notification part comme toujours.
        #expect(!PlanAlarmes.part(fin, t: fin - 5))
        #expect(!PlanAlarmes.part(fin, t: fin + 60))
    }

    @Test func soixanteMinutesCouvertesParLesAlarmes() {
        let (a, m) = aide()
        let s = session(a, m, t: t0)
        let p = PlanAlarmes.plan(PlanAlarmes.echeances([(s, a)], t: t0), t: t0)
        #expect(p.vitales.count == PlanAlarmes.maxVitales)
        #expect(p.vitales.last!.date.timeIntervalSince(t0) >= PlanAlarmes.visee)
        #expect(p.assureJusqua == nil)
        // Couvertes par une alarme : aucune notification d'échéance en plus, les signaux d'avant restent.
        let parAlarme = Set(p.vitales.map { "ac|" + $0.cle })
        #expect(!p.notifications.contains { parAlarme.contains($0.id) })
        #expect(p.dernieres == [p.vitales.last!.cle])
        #expect(p.vitales.last!.titreAlarme(derniere: true).hasPrefix(PlanAlarmes.motDerniere))
    }

    @Test func sansAlarmesLesNotificationsCouvrentLHeure() {
        let (a, m) = aide()
        let s = session(a, m, t: t0)
        let p = PlanAlarmes.plan(PlanAlarmes.echeances([(s, a)], t: t0), t: t0, vitalesOk: false)
        // 30 échéances et leurs 30 signaux = 60 : l'heure tient tout juste.
        #expect(p.notifications.count == 60)
        #expect(p.assureJusqua == nil)
        let der = p.notifications.last { !$0.id.hasSuffix("|avant") }!
        // A2069 : l'annonce ne porte pas de durée, elle resterait affichée quand le temps a passé.
        #expect(p.notifications.filter { $0.id.hasSuffix("|avant") }.allSatisfy { $0.titre.hasSuffix(" bientôt") })
        #expect(der.titre == PlanAlarmes.motDerniere && der.date.timeIntervalSince(t0) == 3600)
    }

    @Test func deuxSessionsLeDisent() {
        let (a, m) = aide(vital: false), (b, n) = aide(vital: false)
        let s1 = session(a, m, t: t0), s2 = session(b, n, t: t0.addingTimeInterval(30))
        let t = t0.addingTimeInterval(40)
        let p = PlanAlarmes.plan(PlanAlarmes.echeances([(s1, a), (s2, b)], t: t), t: t)
        #expect(p.notifications.count <= PlanAlarmes.maxNotifications)
        let fin = try! #require(p.assureJusqua)
        #expect(fin > t.addingTimeInterval(20 * 60) && fin < t.addingTimeInterval(PlanAlarmes.visee))
        // Chaque minuteur dit sa dernière alarme ; les plus proches d'abord, sans trou avant `assureJusqua`.
        #expect(p.dernieres.count == 2)
        let ech = PlanAlarmes.echeances([(s1, a), (s2, b)], t: t)
        #expect(ech.filter { $0.date <= fin }.allSatisfy { p.couvertes.contains($0.cle) })
    }

    /// La réserve d'alarmes épuisée : la suite part en notifications (qui ne passent pas le silencieux), mais la dernière
    /// alarme le dit, et l'heure assurée est la sienne.
    @Test func laLimiteDesAlarmesPasseAuxNotificationsEtLeDit() {
        let (a, m) = aide()
        let s = session(a, m, t: t0)
        let ech = PlanAlarmes.echeances([(s, a)], t: t0)
        let p = PlanAlarmes.plan(ech, t: t0, vitalesMax: 5)
        #expect(p.vitales.count == 5)
        #expect(p.notifications.contains { $0.id == "ac|" + ech[5].cle })
        #expect(p.dernieres.contains(p.vitales.last!.cle))
        #expect(p.assureJusqua == p.vitales.last!.date)
        // Le même plan relu d'après ce qui a été posé (`parAlarme`) dit la même chose.
        let q = PlanAlarmes.plan(ech, t: t0, parAlarme: Set(p.vitales.map(\.cle)))
        #expect(q.dernieres.contains(p.vitales.last!.cle) && q.assureJusqua == p.vitales.last!.date)
    }

    /// Alarmes refusées : les notifications sont la seule couverture, l'heure assurée est la leur.
    @Test func sansAlarmesLHeureEstCelleDesNotifications() {
        let (a, m) = aide(avant: nil, secondes: 30)
        let s = session(a, m, t: t0)
        let p = PlanAlarmes.plan(PlanAlarmes.echeances([(s, a)], t: t0), t: t0, vitalesOk: false)
        #expect(p.assureJusqua == t0.addingTimeInterval(60 * 30))
    }

    @Test func pauseEtRacsNeLaissentRien() {
        let (a, m) = aide()
        var s = session(a, m, t: t0)
        s.pause(m, t: t0.addingTimeInterval(30))
        #expect(PlanAlarmes.echeances([(s, a)], t: t0.addingTimeInterval(31)).isEmpty)
    }

    @Test func uneRelanceGardeLaCleEtDeplaceLHeure() {
        let (a, m) = aide()
        var s = session(a, m, t: t0)
        let avant = PlanAlarmes.echeances([(s, a)], t: t0.addingTimeInterval(50))
        s.relancer(m, t: t0.addingTimeInterval(50))
        let apres = PlanAlarmes.echeances([(s, a)], t: t0.addingTimeInterval(50))
        #expect(avant[0].cle == apres[0].cle)
        #expect(apres[0].date.timeIntervalSince(avant[0].date) == 50)
    }

    @Test func unCycleSimpleNEstPasUneDerniere() {
        let (a, m) = aide(vital: false, boucle: false)
        let s = session(a, m, t: t0)
        let p = PlanAlarmes.plan(PlanAlarmes.echeances([(s, a)], t: t0), t: t0)
        #expect(p.notifications.count == 2 && p.dernieres.isEmpty && p.assureJusqua == nil)
        #expect(p.notifications.last!.titre == "Fin du minuteur")
    }
}

/// Retour d'essai (31/12, iPhone) : « l'app pense qu'elle a été fermée » en cochant une étape qui lance un minuteur. L'avis
/// « App fermée : alarmes jusqu'à… » paraissait 40 min avant d'être utile, alors que chaque retour dans l'app repousse l'heure.
@Suite("Alarmes · l'avis à l'écran") struct AvisAlarmesTests {
    @Test func unDeuxiemeCycleNAfficheRienTantQueLHeureEstLoin() throws {
        var a = Exemples.aides().first { $0.commun.code == "ACR" }!
        let l = a.minuteurs.indices.filter { a.minuteurs[$0].nature == .cycle }
        for i in l { a.minuteurs[i].boucle = true }
        let t = Date(timeIntervalSince1970: 1_800_000_000)
        var s = Session(aide: a, debut: t)
        for i in l { s.demarrer(a.minuteurs[i].id, t: t) }
        let fin = try #require(PlanAlarmes.plan(PlanAlarmes.echeances([(s, a)], t: t), t: t, vitalesOk: false).assureJusqua)
        #expect(fin.timeIntervalSince(t) > 40 * 60)
        #expect(PlanAlarmes.aDire(fin, t: t) == nil)
        #expect(PlanAlarmes.aDire(fin, t: fin.addingTimeInterval(-240)) == fin)
        #expect(PlanAlarmes.aDire(nil, t: t) == nil)
    }

    /// Sa capture : un cycle de 20 s, « App fermée : alarmes jusqu'à » vingt minutes plus tard, dès la coche. App ouverte,
    /// chaque tour repousse l'heure d'autant : l'avis ne paraît jamais.
    @Test(arguments: [nil, 5]) func appOuverteLHeureReculeAChaqueCycle(_ avant: Int?) throws {
        var a = Exemples.aides().first { $0.commun.code == "ACR" }!
        let i = try #require(a.minuteurs.firstIndex { $0.boucle })
        a.minuteurs[i].secondes = 20; a.minuteurs[i].signalAvant = avant
        let t0 = Date(timeIntervalSince1970: 1_800_000_000)
        var s = Session(aide: a, debut: t0)
        s.demarrer(a.minuteurs[i].id, t: t0)
        for k in 0..<180 {   // une heure
            let t = t0.addingTimeInterval(Double(k * 20) + 0.2)
            _ = s.avancer(aide: a, t: t)
            let fin = try #require(PlanAlarmes.plan(PlanAlarmes.echeances([(s, a)], t: t), t: t, vitalesOk: false).assureJusqua)
            #expect(abs(fin.timeIntervalSince(t) - (avant == nil ? 1200 : 600)) < 21)
            #expect(PlanAlarmes.aDire(fin, t: t) == nil)
        }
    }

    /// A2144 : la montre n'a pas d'alarme du système ; un minuteur vital y est une notification, et une pause la retire.
    @Test func laMontreSeuleConfieToutAuxNotifications() throws {
        var a = Exemples.aides().first { $0.commun.code == "ACR" }!
        let i = try #require(a.minuteurs.firstIndex { $0.boucle })
        a.minuteurs[i].vital = true; a.minuteurs[i].secondes = 120; a.minuteurs[i].signalAvant = 10
        let t = Date(timeIntervalSince1970: 1_800_000_000)
        var s = Session(aide: a, debut: t)
        s.demarrer(a.minuteurs[i].id, t: t)
        let p = PlanAlarmes.plan(PlanAlarmes.echeances([(s, a)], t: t), t: t, vitalesOk: false, signal: false)
        #expect(p.vitales.isEmpty)
        #expect(!p.notifications.contains { $0.id.hasSuffix("|avant") })   // rien ne passe devant l'échéance
        #expect(p.notifications.contains { abs($0.date.timeIntervalSince(t) - 120) < 0.01 && $0.id.hasPrefix("ac|\(s.id)|") })
        s.pause(a.minuteurs[i].id, t: t.addingTimeInterval(30))
        #expect(PlanAlarmes.echeances([(s, a)], t: t.addingTimeInterval(30)).isEmpty)
    }

    @Test func laMontreAnnonceEnAvanceAvecLHeureExacte() throws {
        let a = Exemples.aides().first { $0.commun.code == "ACR" }!
        let m = try #require(a.minuteurs.first { $0.boucle })
        let t = Date(timeIntervalSince1970: 1_800_000_000)   // 8:00:00 UTC
        var s = Session(aide: a, debut: t)
        s.demarrer(m.id, t: t)
        func plan(_ q: Date) -> PlanAlarmes.Plan {
            PlanAlarmes.plan(PlanAlarmes.echeances([(s, a)], t: q), t: q, vitalesOk: false, signal: false, avance: PlanAlarmes.avanceMontre)
        }
        let n = try #require(plan(t).notifications.first)
        let fin = t.addingTimeInterval(Double(m.secondes))
        #expect(abs(n.due.timeIntervalSince(fin)) < 0.01)
        #expect(abs(n.due.timeIntervalSince(n.date) - 15) < 0.01)
        #expect(n.titre.hasSuffix("à\u{00A0}" + PlanAlarmes.heureExacte(fin)))
        // Dans les quinze dernières secondes, même identité et même heure : la montre sait qu'elle est déjà partie.
        let tard = try #require(plan(fin.addingTimeInterval(-5)).notifications.first)
        #expect(tard.id == n.id && abs(tard.due.timeIntervalSince(n.due)) < 0.01)
        #expect(PlanAlarmes.heureExacte(t, fuseau: TimeZone(identifier: "UTC")!) == "8:00:00")
        // L'iPhone n'annonce rien en avance.
        let tel = try #require(PlanAlarmes.plan(PlanAlarmes.echeances([(s, a)], t: t), t: t, vitalesOk: false, signal: false).notifications.first)
        #expect(tel.date == tel.due && !tel.titre.contains(":"))
    }

    @Test func uneSessionOublieeNePrevientPlus() {
        let t = Date(timeIntervalSince1970: 1_800_000_000)
        #expect(!PlanAlarmes.suivie(vue: nil, t: t))
        #expect(PlanAlarmes.suivie(vue: t.addingTimeInterval(-3600), t: t))
        #expect(!PlanAlarmes.suivie(vue: t.addingTimeInterval(-3 * 3600), t: t))
    }
}
