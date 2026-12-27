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
    /// Le chevron au bout de la capsule ouvre la Conduite (la PWA n'a pas de touche « Conduite » au quai).
    var conduite: (() -> Void)? = nil
    /// Trois colonnes : minuteurs et compteurs vivent dans la colonne de la Conduite ; la capsule ne dit que la session
    /// et ce qui sonne.
    var seulementSession = false

    var body: some View {
        // Un minuteur échu et pas encore « Vu » passe en tête, toujours à l'écran : sur iPhone, l'alarme d'adrénaline
        // partait hors de l'écran à droite (essai TestFlight). Une alarme s'annonce sur place (règle 11).
        // Puis la capsule NE DÉFILE PAS (comme `#cbTimers`) : quand tout ne tient pas, les compteurs cèdent leur place
        // en partant de la fin (`krRang`, A970) — ils restent dans la Conduite, à un toucher du chevron.
        let alarmes = aide.minuteurs.filter { enAlarme($0) }
        let n = aide.compteurs.count
        HStack(spacing: 6) {
            ForEach(alarmes) { m in TuileMinuteur(aide: aide, session: session, minuteur: m) }
            if seulementSession {
                SegmentSession(debut: session.debut).frame(maxWidth: .infinity, alignment: .leading)
            } else {
            ViewThatFits(in: .horizontal) {
                ForEach(Array(stride(from: n, through: 0, by: -1)), id: \.self) { k in rangee(compteurs: k, session: true) }
                rangee(compteurs: 0, session: false)
                ScrollView(.horizontal, showsIndicators: false) { rangee(compteurs: n, session: true) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            }
            if let conduite {
                Button(action: conduite) {
                    Image(systemName: "chevron.right").font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Color.Contrat.ink2)
                        .frame(width: 32, height: 52).contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Ouvrir la Conduite")
            }
        }
        .padding(6)
        .background(Color.Contrat.work, in: .rect(cornerRadius: Mesure.cardR))
        .overlay(RoundedRectangle(cornerRadius: Mesure.cardR).strokeBorder(Color.Contrat.workLine, lineWidth: 1))
        .shadow(color: Color.Contrat.ombre, radius: 8, y: 6)
    }

    private func rangee(compteurs k: Int, session montrerSession: Bool) -> some View {
        HStack(spacing: 6) {
            if montrerSession { SegmentSession(debut: session.debut) }
            ForEach(aide.minuteurs.filter { !enAlarme($0) }) { m in TuileMinuteur(aide: aide, session: session, minuteur: m) }
            ForEach(aide.compteurs.prefix(k)) { c in TuileCompteur(aide: aide, session: session, compteur: c) }
            if k < aide.compteurs.count { plus(aide.compteurs.count - k) }
        }
        .fixedSize(horizontal: true, vertical: false)
    }

    /// Le « +n » des compteurs qui n'ont pas trouvé place : jamais sacrifié (l'annonce ECAM de `#cbTimers`). Rien ne
    /// quitte la capsule sans le dire ; un toucher ouvre la Conduite, où ils sont tous.
    @ViewBuilder private func plus(_ n: Int) -> some View {
        let t = Text("+\(n)").font(.mono(Mesure.tStepL, .bold, relativeTo: .title3)).foregroundStyle(Color.Contrat.ink)
            .padding(.horizontal, 10).frame(minWidth: 44, minHeight: 52)
            .background(Color.Contrat.ink.opacity(0.06), in: .rect(cornerRadius: Mesure.r1))
        let dit = n == 1 ? "1 compteur de plus, dans la Conduite" : "\(n) compteurs de plus, dans la Conduite"
        if let conduite {
            Button(action: conduite) { t }.buttonStyle(.plain).accessibilityLabel(dit)
        } else {
            t.accessibilityLabel(dit)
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
        .foregroundStyle(couleur).lineLimit(2).multilineTextAlignment(.leading)
        .modifier(BorneLargeur(max: 140))
}

/// Un nom de tuile ne prend jamais plus que `max` : au-delà il passe sur deux lignes (`#cbTimers .seg-l`, max-width
/// 96-150 px et `line-clamp:2`). Sans cette borne, la capsule — qui ne défile pas — donnait à « Réévaluation après
/// adrénaline », sur une seule ligne, toute la largeur de l'iPhone, et le compteur « Adrénaline IM » partait hors de
/// l'écran sans rien qui le dise (essai sur iPhone, Anaphylaxie). Un `frame(maxWidth:)` ne suffit pas : sous
/// `fixedSize`, il reçoit une proposition vide et laisse le texte déborder sur sa ligne unique.
struct BorneLargeur: ViewModifier {
    let max: CGFloat
    func body(content: Content) -> some View { Borne(max: max) { content } }
}

private struct Borne: Layout {
    let max: CGFloat
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let v = subviews.first else { return .zero }
        let ideal = v.sizeThatFits(.unspecified)
        let w = min(ideal.width, max, proposal.width ?? .infinity)
        return CGSize(width: w, height: v.sizeThatFits(ProposedViewSize(width: w, height: nil)).height)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: bounds.origin, anchor: .topLeading,
                              proposal: ProposedViewSize(width: bounds.width, height: bounds.height))
    }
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
                    .font(.ui(Mesure.tMeta, .semibold, relativeTo: .caption)).foregroundStyle(Color.Contrat.ink)
                    .lineLimit(2).multilineTextAlignment(.leading).modifier(BorneLargeur(max: 140))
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
            if session.adHoc.minuteurs.contains(where: { $0.id == minuteur.id }) {
                Button("Retirer ce minuteur", systemImage: "xmark", role: .destructive) {
                    bibliotheque.modifier(aide) { $0.retirerAdHoc(minuteur.id, t: .now) }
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
                    .modifier(BorneLargeur(max: 110))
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
            if session.adHoc.compteurs.contains(where: { $0.id == compteur.id }) {
                Button("Retirer ce compteur", systemImage: "xmark", role: .destructive) {
                    bibliotheque.modifier(aide) { $0.retirerAdHoc(compteur.id, t: .now) }
                }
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
