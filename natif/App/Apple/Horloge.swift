import SwiftUI
#if os(iOS)
import UIKit
#endif
import AidesBibliotheque
import AidesModele
import AidesMoteur

/// L'HORLOGE DES SESSIONS : une seule, pour toute l'app, qui fait avancer les minuteurs de TOUTES les sessions vives,
/// prévient avant l'échéance (signal écrit par l'auteur) et sonne à l'échéance — où que l'on soit (accueil, autre
/// aide, Moi). Elle vivait dans l'écran de session : fermé, plus rien ne sonnait (audit, « Cassé ou dangereux »).
///
/// En arrière-plan, le système prend le relais : chaque session vive pose ses notifications locales (`Alarmes`) ;
/// au retour, elles sont retirées et l'horloge reprend.
@MainActor
@Observable
final class Horloge {
    /// L'horloge d'un essai (« Essayer », A2006) : elle fait avancer les minuteurs du brouillon et sonne, mais ne touche
    /// jamais à ce que le système tient pour les vraies sessions (notifications, alarmes vitales, activité en direct).
    let essai: Bool
    init(essai: Bool = false) { self.essai = essai }

    /// Le nombre d'échéances sonnées : le retour haptique de l'écran de session le suit.
    private(set) var alarmes = 0

    /// Une échéance sonnée pendant que sa session n'est pas à l'écran (`onTimerFired` → `showBanner` de la PWA). Un cycle
    /// qui repart seul (`boucle`) n'est jamais « échu » au sens de `estEchu` (`tmIsDue`, conforme) : sans cette annonce,
    /// on entendait la fin du cycle RCP sans voir laquelle (essai iPhone, `testLAlarmeSAnnonceHorsDeLaSession`). Un cycle
    /// simple, lui, reste échu jusqu'à « Vu » et se dit déjà par `estEchu` : il n'est pas annoncé deux fois.
    /// `t` : l'heure de l'échéance. L'annonce s'efface quinze secondes après elle (A2087) : elle restait tout le cycle
    /// suivant, et l'accueil demandait encore l'analyse 98 s plus tard (mesuré sur iPhone).
    struct Annonce: Identifiable, Hashable { let aide: String; let minuteur: String; let t: Date; var id: String { aide + ":" + minuteur } }
    private(set) var annonces: [Annonce] = []
    /// Les sessions à l'écran : leurs échéances s'y voient sur place (la tuile clignote), sans annonce.
    @ObservationIgnored private var aEcran: [String: Int] = [:]

    func montrer(_ aide: String) { aEcran[aide, default: 0] += 1; retirer(aide) }
    func cacher(_ aide: String) { if let n = aEcran[aide] { aEcran[aide] = n > 1 ? n - 1 : nil } }
    /// La session est rouverte (« Reprendre », ou son écran paraît) : ses annonces partent.
    func retirer(_ aide: String) { if annonces.contains(where: { $0.aide == aide }) { annonces.removeAll { $0.aide == aide } } }
    /// Le cycle qui vient de repartir seul : son numéro et l'heure de l'échéance. L'écran dit quinze secondes ce qui vient de
    /// sonner (`LigneMeneur`), comme l'activité en direct ; sans cela, un cycle qui boucle ne disait rien à l'écran.
    private(set) var repartis: [String: (cycle: Int, t: Date)] = [:]
    func vientDeSonner(_ s: Session, _ m: Minuteur, t: Date) -> Bool {
        guard m.boucle, let r = repartis[s.id + ":" + m.id], let e = s.minuteurs[m.id], e.enMarche, e.cycles == r.cycle,
              (e.toursSeuls ?? 0) > 0 else { return false }   // « ✓ Analyse » touché après l'échéance : le tour repart, l'annonce a fini (A2089)
        return AnnonceCycle.vive(r.t, t: t)
    }
    /// L'horloge de l'app (jamais celle d'un essai) : « Arrêter » et « Vu », touchés hors de l'app, passent par des intentions.
    private(set) static weak var courante: Horloge?
    /// L'échéance vient d'être vue hors de l'app (« Arrêter » de l'alarme, « Vu » de la carte) : elle ne se dit plus nulle part
    /// ici (A2087). La session l'a déjà passée (`vuADistance`) : le prochain battement n'en retrouve rien.
    func vueHorsDeLApp(_ aide: String, session: String, minuteur: String) {
        annonces.removeAll { $0.aide == aide && $0.minuteur == minuteur }
        repartis[session + ":" + minuteur] = nil
    }
    @ObservationIgnored private var prevenus: Set<String> = []
    @ObservationIgnored private var tache: Task<Void, Never>?
    /// L'état des minuteurs en marche au dernier battement : quand il change (départ, pause, reprise, session close),
    /// les notifications sont réconciliées (`Alarmes`).
    @ObservationIgnored private var signature = ""

    /// Lance l'horloge une fois ; au lancement de l'app, retire les notifications d'un lancement précédent (une app
    /// tuée ne les retire jamais elle-même : elles sonnaient pour une session déjà close).
    func lancer(_ b: Bibliotheque) {
        guard tache == nil else { return }
        if essai { tache = Task { while !Task.isCancelled { self.battre(b); try? await Task.sleep(for: .milliseconds(250)) } }; return }
        Self.courante = self
        // Au lancement, la file du système est relue : ce qui reste d'une app tuée et n'appartient à aucune session vive
        // part, ce qui manque à une session reprise est posé.
        Alarmes.retirerAffichees()
        // Une alarme vitale d'un lancement précédent (app tuée) : l'app est au premier plan, elle sonne elle-même. Pas
        // quand c'est « Arrêter » d'une alarme qui relance l'app en arrière-plan (A2036) : les suivantes doivent rester.
        #if os(iOS)
        if UIApplication.shared.applicationState != .background { AlarmesVitales.retirer() }
        #else
        AlarmesVitales.retirer()
        #endif
        Alarmes.auLancement(b)
        tache = Task {
            while !Task.isCancelled {
                self.battre(b)
                try? await Task.sleep(for: .milliseconds(250))
            }
        }
    }

    /// Un autre espace s'ouvre (connexion ou déconnexion d'un compte, A2013) : l'horloge bat pour sa bibliothèque.
    func changer(_ b: Bibliotheque) {
        tache?.cancel(); tache = nil
        lancer(b)
    }

    /// L'app change de plan : les notifications sont déjà posées (dès le départ d'un minuteur) ; on réconcilie encore, et
    /// au premier plan on retire celles déjà affichées.
    func phase(_ p: ScenePhase, _ b: Bibliotheque) {
        guard !essai else { return }
        switch p {
        case .background: Alarmes.enArrierePlan(b); AlarmesVitales.phase(p, b)
        case .active: AlarmesVitales.phase(p, b); Alarmes.retirerAffichees(); Alarmes.reconcilier(b)
        default: break   // inactif (centre de contrôle, appel) : l'app tourne et sonne encore elle-même
        }
    }

    private func battre(_ b: Bibliotheque) {
        let t = Date.now
        let sig = b.sessions.keys.sorted().map { id -> String in
            guard let s = b.sessions[id] else { return id }
            return id + ":" + s.minuteurs.keys.sorted().compactMap { k -> String? in
                guard let m = s.minuteurs[k], m.enMarche else { return nil }
                return "\(k)@\(m.depuis?.timeIntervalSince1970 ?? 0)+\(m.ecouleMs)#\(m.cycles)"
            }.joined(separator: ",")
        }.joined(separator: ";")
        if sig != signature { signature = sig; if !essai { Alarmes.reconcilier(b); AlarmesVitales.changement(b) } }
        for id in b.sessions.keys.sorted() {
            guard let aide = b.aideEnSession(id), let vive = b.session(pour: aide) else { continue }
            // Rien ne tourne : rien à faire avancer, et aucun passage par `modifier` (la boucle bat quatre fois par seconde
            // et l'essai a vu le fil principal saturé sur un simulateur lent).
            guard vive.minuteurs.values.contains(where: { $0.enMarche }) else { continue }
            var nouveaux: [String] = []
            let cyclesAvant = vive.minuteurs.mapValues(\.cycles)
            b.modifier(aide) { nouveaux = $0.avancer(aide: aide, t: t) }
            guard let s = b.session(pour: aide) else { continue }
            let avance = !nouveaux.isEmpty
            // A2087 : un cycle qui boucle, constaté longtemps après son échéance (app rouverte), a déjà été dit par le système :
            // ni son, ni éclat, ni annonce. Un cycle simple reste échu jusqu'à « Vu » : il sonne, même tard.
            nouveaux.removeAll { id in
                aide.minuteurs.contains { $0.id == id && $0.boucle } && !AnnonceCycle.vive(s.derniereEcheance(id, aide: aide), t: t)
            }
            for m in aide.minuteurs where m.nature == .cycle {
                guard let pre = m.signalAvant, m.secondes > pre, s.minuteurs[m.id]?.enMarche == true,
                      let r = s.restant(m.id, aide: aide, t: t) else { continue }
                let cle = "\(s.id):\(m.id):\(s.minuteurs[m.id]?.cycles ?? 0)"
                // A1548 (PWA v6.67.1) : une relance (geste compté, étape cochée, ⟲) remet le temps à zéro sans changer le
                // numéro du cycle. Hors de sa fenêtre, le signal se réarme : une fois par PASSAGE, pas par numéro.
                if r > Double(pre) { prevenus.remove(cle); continue }
                if r > 0 && r <= Double(pre) && !prevenus.contains(cle) {
                    prevenus.insert(cle)
                    Son.partage.signalAvant()
                }
            }
            if !nouveaux.isEmpty {
                for id in nouveaux {
                    guard let def = aide.minuteurs.first(where: { $0.id == id }) else { continue }
                    if def.boucle && aEcran[aide.id] == nil {
                        annonces.removeAll { $0.aide == aide.id && $0.minuteur == id }
                        annonces.append(Annonce(aide: aide.id, minuteur: id, t: s.derniereEcheance(id, aide: aide) ?? t))
                    }
                    // `announce()` de la PWA, session à l'écran ou non : un lecteur d'écran entend LEQUEL et SUR QUELLE aide,
                    // sans rien poser par-dessus l'écran.
                    let nom = def.court ?? Libelle.parties(def.libelle).nom
                    let mot = def.aEcheance.isEmpty ? nom : nom + " — " + def.aEcheance
                    AccessibilityNotification.Announcement("Minuteur terminé : \(mot) — \(aide.titre)").post()
                }
                for m in aide.minuteurs where m.boucle && nouveaux.contains(m.id) { repartis[s.id + ":" + m.id] = (s.minuteurs[m.id]?.cycles ?? 0, s.derniereEcheance(m.id, aide: aide) ?? t) }
                alarmes += 1
                // A2003 : en arrière-plan, une échéance confiée à une alarme du système ne sonne pas une seconde fois.
                // A2036 : par échéance — le cycle qui vient de finir porte le numéro d'avant le pas.
                if !nouveaux.allSatisfy({ AlarmesVitales.couvre(s.id, $0, cycle: cyclesAvant[$0] ?? 0) }) {
                    Son.partage.fin()
                    Alarme.sonner()
                }
            }
            if avance, !essai { ActiviteEnDirect.mettreAJour(s, aide: aide); AlarmesVitales.taireAnciennes(t) }
        }
        // Une annonce passée s'efface ; une session terminée emporte les siennes, un cycle arrêté (« RACS ») aussi.
        func finie(_ n: Annonce) -> Bool { !AnnonceCycle.vive(n.t, t: t) || b.sessions[n.aide]?.minuteurs[n.minuteur]?.enMarche != true }
        if annonces.contains(where: finie) { annonces.removeAll(where: finie) }
        // Le métronome ne bat que si son cycle tourne, dans une session encore vive.
        if !essai, let m = Son.partage.metronome,
           !b.sessions.values.contains(where: { $0.minuteurs[m.minuteur]?.enMarche == true }) {
            Son.partage.arreterMetronome()
        }
    }
}

extension Horloge {
    /// L'essai fermé : sa boucle s'arrête (elle tenait la bibliothèque jetable).
    func arreter() { tache?.cancel(); tache = nil }
}
