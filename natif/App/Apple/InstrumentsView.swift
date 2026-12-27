import SwiftUI
import AidesBibliotheque
import AidesModele
import AidesMoteur

/// LA CAPSULE DE SESSION (direction A, A1535 — `#cbTimers` de la PWA) : une carte blanche en tête du mode crise, faite
/// de segments — « ● SESSION » et sa durée, puis chaque minuteur (prêt, en marche, échu), puis chaque compteur.
/// Un toucher lance ou met en pause un minuteur, ajoute au compteur ; le menu (appui long) remet à zéro ou retire.
/// « RACS » se MAINTIENT (A1181) — un geste qui arrête un cycle de réanimation ne part pas sur un effleurement.
struct InstrumentsView: View {
    let aide: Aide
    let session: Session

    var body: some View {
        // Un minuteur échu et pas encore « Vu » sort de la rangée qui défile et passe en tête, toujours à l'écran : sur
        // iPhone, la rangée ne tient pas et défile, et l'alarme d'adrénaline partait hors de l'écran à droite (essai
        // TestFlight). Une alarme s'annonce sur place (règle 11), jamais dans une partie cachée de la capsule.
        let alarmes = aide.minuteurs.filter { enAlarme($0) }
        HStack(spacing: 6) {
            ForEach(alarmes) { m in TuileMinuteur(aide: aide, session: session, minuteur: m) }
            ViewThatFits(in: .horizontal) {
                rangee
                ScrollView(.horizontal, showsIndicators: false) { rangee }
            }
        }
        .padding(6)
        .background(Color.Contrat.work, in: .rect(cornerRadius: Mesure.cardR))
        .overlay(RoundedRectangle(cornerRadius: Mesure.cardR).strokeBorder(Color.Contrat.workLine, lineWidth: 1))
        .shadow(color: Color.Contrat.ombre, radius: 8, y: 6)
    }

    private var rangee: some View {
        HStack(spacing: 6) {
            SegmentSession(debut: session.debut)
            ForEach(aide.minuteurs.filter { !enAlarme($0) }) { m in TuileMinuteur(aide: aide, session: session, minuteur: m) }
            ForEach(aide.compteurs) { c in TuileCompteur(aide: aide, session: session, compteur: c) }
        }
    }

    private func enAlarme(_ m: Minuteur) -> Bool {
        session.estEchu(m.id, aide: aide) && !(session.minuteurs[m.id]?.vu ?? false)
    }
}

/// « mm:ss » à deux chiffres (« 00:01 »), comme la capsule de la PWA ; « h:mm:ss » au-delà d'une heure.
func mmss(_ s: TimeInterval) -> String {
    let t = max(0, Int(s.rounded(.down)))
    let h = t / 3600, m = (t % 3600) / 60, sec = t % 60
    return h > 0 ? String(format: "%d:%02d:%02d", h, m, sec) : String(format: "%02d:%02d", m, sec)
}

/// L'étiquette d'un segment : capitales 12/800, interlettrage .07 em.
private func etiquetteSeg(_ t: String, _ couleur: Color) -> some View {
    Text(t).font(.ui(Mesure.tCap, .heavy, relativeTo: .caption)).textCase(.uppercase).tracking(0.84)
        .foregroundStyle(couleur).lineLimit(1)
}

/// « ● SESSION 00:01 » : la durée de la session (le vert du système nominal, A1314 — un point ET un mot).
struct SegmentSession: View {
    let debut: Date
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Circle().fill(Color.Contrat.ok).frame(width: 6, height: 6)
                etiquetteSeg("Session", Color.Contrat.ok)
            }
            TimelineView(.periodic(from: .now, by: 1)) { ctx in
                Text(mmss(ctx.date.timeIntervalSince(debut)))
                    .font(.mono(Mesure.tVal, .bold, relativeTo: .title2))
                    .foregroundStyle(Color.Contrat.ink)
            }
        }
        .padding(.leading, 8).padding(.trailing, 12)
        .frame(minHeight: 52)
        .overlay(alignment: .trailing) { Rectangle().fill(Color.Contrat.line).frame(width: 1).padding(.vertical, 6) }
        .accessibilityElement(children: .combine)
    }
}

struct TuileMinuteur: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let aide: Aide
    let session: Session
    let minuteur: Minuteur
    @State private var menu = false

    var body: some View {
        let etat = session.minuteurs[minuteur.id] ?? EtatMinuteur()
        let echu = session.estEchu(minuteur.id, aide: aide)
        let alarme = echu && !etat.vu
        let nom = minuteur.court ?? Libelle.parties(minuteur.libelle).nom
        // Seul le temps se redessine au rythme de l'horloge : le menu de la tuile (« Remettre à zéro »), posé hors de la
        // `TimelineView`, n'est plus refait quatre fois par seconde — il se fermait aussitôt ouvert (essai sur iPad).
        VStack(alignment: .leading, spacing: 2) {
            if echu {
                etiquetteSeg("△ " + (minuteur.aEcheance.isEmpty ? nom : minuteur.aEcheance), Color.Contrat.crit)
            } else if etat.enMarche {
                Text((etat.cycles > 0 ? "\(etat.cycles + 1) · " : "") + nom + (minuteur.nature == .cycle ? " dans" : ""))
                    .font(.ui(Mesure.tMeta, .semibold, relativeTo: .caption)).foregroundStyle(Color.Contrat.ink).lineLimit(1)
            } else {
                etiquetteSeg("▸ " + nom, Color.Contrat.ink)
            }
            TimelineView(.periodic(from: .now, by: 0.25)) { ctx in
                VStack(alignment: .leading, spacing: 3) {
                    Text(affichage(ctx.date))
                        .font(.mono(Mesure.tStepL, etat.enMarche || echu ? .bold : .semibold, relativeTo: .title3))
                        .foregroundStyle(echu ? Color.Contrat.crit : (etat.enMarche ? Color.Contrat.ink : Color.Contrat.ink2))
                        .contentTransition(.numericText())
                    if etat.enMarche, minuteur.nature == .cycle, minuteur.secondes > 0,
                       let r = session.restant(minuteur.id, aide: aide, t: ctx.date) {
                        // La jauge du cycle : ce qui reste, à la largeur du segment.
                        GeometryReader { g in
                            Capsule().fill(Color.Contrat.ink2.opacity(0.25))
                                .overlay(alignment: .leading) {
                                    Capsule().fill(Color.Contrat.ink2)
                                        .frame(width: g.size.width * max(0, min(1, r / Double(minuteur.secondes))))
                                }
                        }
                        .frame(height: 3)
                    }
                }
            }
        }
        .padding(.horizontal, 10)
        .frame(minWidth: 96, maxWidth: .infinity, minHeight: 52, alignment: .leading)
        .background(fond(etat, echu), in: .rect(cornerRadius: Mesure.r1))
        .overlay {
            if alarme {
                RoundedRectangle(cornerRadius: Mesure.r1).strokeBorder(Color.Contrat.critLine, lineWidth: 2)
            } else if !etat.enMarche && !echu {
                RoundedRectangle(cornerRadius: Mesure.r1).strokeBorder(Color.Contrat.lineStrong, lineWidth: 1)
            }
        }
        .contentShape(.rect)
        // Maintenir ouvre les actions de la tuile. Pas de `contextMenu` : sur iPad il ne s'ouvrait jamais ici (essai
        // TestFlight) — l'écran de session se redessine plusieurs fois par seconde et l'aperçu du menu était annulé.
        // L'appui long pose un état, la feuille de choix tient d'un rendu à l'autre.
        .onTapGesture { basculer(etat) }
        .onLongPressGesture(minimumDuration: 0.5) { menu = true }
        .confirmationDialog(minuteur.libelle, isPresented: $menu, titleVisibility: .visible) {
            Button("Remettre à zéro", systemImage: "arrow.counterclockwise") {
                bibliotheque.modifier(aide) { $0.remettre(minuteur.id) }
            }
            if let reprise = minuteur.reprise, !etat.enMarche, etat.arreteDepuis != nil {
                Button(reprise, systemImage: "play.fill") {
                    bibliotheque.modifier(aide) { $0.reprendreCycle(minuteur.id, aide: aide, t: .now) }
                }
            }
            Button("Annuler", role: .cancel) {}
        }
        .accessibilityAction(named: "Remettre à zéro") { bibliotheque.modifier(aide) { $0.remettre(minuteur.id) } }
        .accessibilityElement(children: .combine)
        .accessibilityHint(etat.enMarche ? "Touchez pour mettre en pause" : "Touchez pour démarrer")
        if alarme {
            // Acquitter (`ack`) : l'échéance reste dite sur la tuile, seule l'annonce se tait (doctrine-js.md J48).
            Button {
                bibliotheque.modifier(aide) { $0.acquitter(minuteur.id) }
            } label: {
                Label("Vu", systemImage: "checkmark")
                    .font(.ui(Mesure.tItem, .heavy, relativeTo: .headline))
                    .foregroundStyle(Color.Contrat.onPrimary)
                    .frame(minWidth: 64, minHeight: 52)
                    .background(Color.Contrat.critLine, in: .rect(cornerRadius: Mesure.r1))
            }
            .buttonStyle(.plain)
            .accessibilityHint("L’échéance est vue : l’alarme se tait")
        }
        if let arret = minuteur.arret, etat.enMarche {
            BoutonMaintenu(titre: arret) {
                bibliotheque.modifier(aide) { $0.arreterCycle(minuteur.id, aide: aide, t: .now) }
            }
        }
    }

    private func fond(_ etat: EtatMinuteur, _ echu: Bool) -> Color {
        if echu { return Color.Contrat.critSoft }
        return etat.enMarche ? Color.Contrat.ink.opacity(0.06) : Color.clear
    }

    private func affichage(_ t: Date) -> String {
        if minuteur.nature == .cycle, let r = session.restant(minuteur.id, aide: aide, t: t) { return mmss(r.rounded(.up)) }
        return mmss(session.ecoule(minuteur.id, t: t))
    }

    private func basculer(_ etat: EtatMinuteur) {
        bibliotheque.modifier(aide) { s in
            if etat.enMarche { s.pause(minuteur.id, t: .now) }
            else {
                if s.estEchu(minuteur.id, aide: aide) { s.remettre(minuteur.id) }
                s.demarrer(minuteur.id, t: .now)
            }
        }
    }
}

/// Un bouton qui ne part qu'après 0,8 s d'appui, et le dit.
struct BoutonMaintenu: View {
    let titre: String
    /// Dans la carte du cycle : un bouton blanc bordé de 56 pt (« RACS » de la PWA) ; dans la capsule, la tuile verte.
    var plein = false
    let action: () -> Void
    @State private var appui = false

    var body: some View {
        Text(titre)
            .font(.ui(plein ? Mesure.tStep : Mesure.tBody, .heavy, relativeTo: .headline))
            .foregroundStyle(plein ? Color.Contrat.ink : Color.Contrat.ok)
            .frame(minWidth: plein ? 96 : 72, minHeight: plein ? 56 : 52)
            .padding(.horizontal, 10)
            .background(appui ? Color.Contrat.doneLine : (plein ? Color.Contrat.work : Color.Contrat.okSoft),
                        in: .rect(cornerRadius: plein ? Mesure.r3 : Mesure.r1))
            .overlay(RoundedRectangle(cornerRadius: plein ? Mesure.r3 : Mesure.r1)
                .strokeBorder(plein ? Color.Contrat.ctlLine : Color.Contrat.doneLine, lineWidth: 1))
            .onLongPressGesture(minimumDuration: 0.8) {
                action()
            } onPressingChanged: { appui = $0 }
            .accessibilityAddTraits(.isButton)
            .accessibilityHint("Maintenez pour confirmer")
            .accessibilityAction { action() }
    }
}

/// Un compteur : le compte en chiffres, son nom à côté ; un toucher ajoute un pas, le menu en retire un.
struct TuileCompteur: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let aide: Aide
    let session: Session
    let compteur: Compteur
    @State private var menu = false

    var body: some View {
            HStack(spacing: 8) {
                Text("\(session.compteurs[compteur.id] ?? compteur.depart)")
                    .font(.mono(Mesure.tStepL, .bold, relativeTo: .title3))
                    .foregroundStyle(Color.Contrat.ink)
                    .contentTransition(.numericText())
                Text(compteur.court ?? Libelle.parties(compteur.libelle).nom)
                    .font(.ui(Mesure.tBody, .semibold, relativeTo: .subheadline))
                    .foregroundStyle(Color.Contrat.ink)
                    .lineLimit(2).multilineTextAlignment(.leading)
            }
            .padding(.horizontal, 10)
            .frame(minWidth: 96, maxWidth: .infinity, minHeight: 52, alignment: .leading)
            .background(Color.Contrat.ink.opacity(0.06), in: .rect(cornerRadius: Mesure.r1))
            .contentShape(.rect)
        // Un toucher ajoute un pas ; maintenir ouvre « Retirer » (même raison que la tuile du minuteur : pas de
        // `contextMenu`, annulé par les rendus de la session sur iPad).
        .onTapGesture { bibliotheque.modifier(aide) { $0.incrementer(compteur.id, aide: aide, t: .now) } }
        .onLongPressGesture(minimumDuration: 0.5) { menu = true }
        .confirmationDialog(compteur.libelle, isPresented: $menu, titleVisibility: .visible) {
            Button("Retirer \(compteur.pas)", systemImage: "minus") {
                bibliotheque.modifier(aide) { $0.decrementer(compteur.id, aide: aide) }
            }
            Button("Annuler", role: .cancel) {}
        }
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { bibliotheque.modifier(aide) { $0.incrementer(compteur.id, aide: aide, t: .now) } }
        .accessibilityAction(named: "Retirer \(compteur.pas)") { bibliotheque.modifier(aide) { $0.decrementer(compteur.id, aide: aide) } }
        .accessibilityLabel("\(compteur.libelle) : \(session.compteurs[compteur.id] ?? compteur.depart)")
        .accessibilityHint("Touchez pour ajouter \(compteur.pas)")
    }
}
