import SwiftUI
#if os(iOS)
import UIKit
#endif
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
    @Environment(\.dynamicTypeSize) private var taille
    @Environment(\.horizontalSizeClass) private var classe
    /// La largeur offerte à la rangée, mémorisée d'une session à l'autre : la première rangée est la bonne dès l'ouverture.
    @State private var dispo: CGFloat = InstrumentsView.derniereDispo
    nonisolated(unsafe) static var derniereDispo: CGFloat = 0

    var body: some View {
        // Un minuteur échu et pas encore « Vu » passe en tête, toujours à l'écran : sur iPhone, l'alarme d'adrénaline
        // partait hors de l'écran à droite (essai TestFlight). Une alarme s'annonce sur place (règle 11).
        // Puis la capsule NE DÉFILE PAS (comme `#cbTimers`) : quand tout ne tient pas, minuteurs et compteurs cèdent leur
        // place dans l'ordre de `krRang` (A970) et le « +n » le dit — tout reste dans la Conduite, à un toucher du chevron.
        let alarmes = aide.minuteurs.filter { enAlarme($0) }
        HStack(spacing: 6) {
            // À sa largeur propre (`fixedSize`) : la tuile s'étire (`maxWidth: .infinity`, faite pour la Conduite), et la
            // pile partageait la place entre elle et la rangée — l'alarme prenait la moitié de la capsule, la place mesurée
            // de la rangée tombait, la session partait en laissant un vide à droite ; et la tuile, proposée plus étroite que
            // son nom, laissait le texte déborder de son bord rouge (« dose », essai iPhone, ACR).
            ForEach(alarmes) { m in
                TuileMinuteur(aide: aide, session: session, minuteur: m, ouvrir: conduite)
                    .fixedSize(horizontal: true, vertical: false)
            }
            if seulementSession {
                SegmentSession(debut: session.debut)
            } else {
            // La variante choisie PAR CALCUL (`CapsuleSession.choisir`, même ordre qu'avant) puis UNE seule rangée construite :
            // `ViewThatFits` construisait chaque variante, 0,45 s du profil de « Démarrer » (essai iPhone, cef876f).
            let v = variante(dispo: dispo)
            rangee(minuteurs: v.m, compteurs: v.c, session: v.s)
                .frame(maxWidth: .infinity, alignment: .leading)
                // La place laissée par les alarmes en tête ; écrite seulement quand elle change (comme le quai).
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { w in
                    if abs(dispo - w) > 0.5 { dispo = w; Self.derniereDispo = w }
                }
            }
            // Plus de chevron (38 pt) : comme `#cbTimers` (A916), la capsule entière ouvre la Conduite — seul un minuteur
            // PRÊT se lance d'un toucher. Le chevron et « RACS » chassaient le cycle RCP en marche de la capsule de l'ACR
            // sur iPhone (essai, 402 pt) ; « RACS » reste dans la Conduite.
        }
        .padding(6)
        .background { RoundedRectangle(cornerRadius: Mesure.cardR).fill(Color.Contrat.work).shadow(color: Color.Contrat.ombre, radius: 8, y: 6) }
        .overlay(RoundedRectangle(cornerRadius: Mesure.cardR).strokeBorder(Color.Contrat.workLine, lineWidth: 1))
    }

    /// Ce que la capsule montre, dans l'ordre où elle le garde (A916, A970, `krRang`) : la session toujours, puis le
    /// premier compteur, le premier minuteur, le deuxième compteur, le deuxième minuteur… Ce qui ne tient pas part
    /// dans le « +n ». Avant, tous les minuteurs étaient gardés : dans l'ACR, « Adrénaline — prochaine dose » chassait la
    /// session et les deux compteurs (captures iPhone).

    private var minuteursRangés: [Minuteur] {
        let autres = aide.minuteurs.filter { !enAlarme($0) }
        // Celui qui tourne d'abord, puis l'ordre de l'aide.
        return autres.filter { session.minuteurs[$0.id]?.enMarche == true } + autres.filter { session.minuteurs[$0.id]?.enMarche != true }
    }

    private func rangee(minuteurs km: Int, compteurs kc: Int, session montrerSession: Bool) -> some View {
        let ms = minuteursRangés
        let cache = (ms.count - km) + (aide.compteurs.count - kc)
        return HStack(spacing: 6) {
            if montrerSession { SegmentSession(debut: session.debut, ouvrir: conduite) }
            ForEach(ms.prefix(km)) { m in TuileMinuteur(aide: aide, session: session, minuteur: m, ouvrir: conduite) }
            ForEach(aide.compteurs.prefix(kc)) { c in TuileCompteur(aide: aide, session: session, compteur: c, ouvrir: conduite) }
            if cache > 0 { plus(cache) }
        }
        .fixedSize(horizontal: true, vertical: false)
    }

    /// Le « +n » de ce qui n'a pas trouvé place : jamais sacrifié (l'annonce ECAM de `#cbTimers`). Rien ne quitte la
    /// capsule sans le dire ; un toucher ouvre la Conduite, où tout est.
    @ViewBuilder private func plus(_ n: Int) -> some View {
        let t = Text("+\(n)").font(.mono(Mesure.tStepL, .bold, relativeTo: .title3)).foregroundStyle(Color.Contrat.ink)
            .padding(.horizontal, 10).frame(minWidth: 44, minHeight: 52)
            .background(Color.Contrat.ink.opacity(0.06), in: .rect(cornerRadius: Mesure.r1))
        let dit = n == 1 ? "1 instrument de plus, dans la Conduite" : "\(n) instruments de plus, dans la Conduite"
        if let conduite {
            Button(action: conduite) { t }.buttonStyle(.appui(0.98)).accessibilityLabel(dit)
        } else {
            t.accessibilityLabel(dit)
        }
    }

    // MARK: Les largeurs, sans construire de vue (`Mesureur`), aux polices, corps, bornes et marges des tuiles.
    // Au doute, la plus large : la rangée choisie est alors la plus étroite, jamais une qui déborde.

    private func variante(dispo: CGFloat) -> CapsuleSession.Variante {
        // Pas encore mesurée (premier affichage, aucun souvenir) : la fenêtre, moins les marges de la tête et de la carte.
        let place = dispo > 0 ? dispo : max(0, FenetreConnue.taille.width - 28 - 12)
        let ms = minuteursRangés
        return CapsuleSession.choisir(session: Double(largeurSession), minuteurs: ms.map { Double(largeur($0)) },
                               compteurs: aide.compteurs.map { Double(largeur($0)) },
                               plus: { Double(largeurPlus($0)) }, espace: 6,
                               // Chaque mesure est arrondie au point supérieur : une rangée juste égale tient, à 0,5 pt près.
                               dispo: Double(place) + 0.5)
    }

    private func corps(_ c: CGFloat, _ style: Font.TextStyle) -> CGFloat { Mesureur.echelle(c, style: style, taille: taille) }
    private func texte(_ t: String, _ police: String, _ c: CGFloat, _ style: Font.TextStyle) -> CGFloat {
        Mesureur.largeur(t, police: police, corps: corps(c, style))
    }
    /// `etiquetteSeg` : capitales 12/800, interlettrage 0,84 pt, bornée (deux lignes au-delà de la borne).
    private func etiquette(_ t: String, max borne: CGFloat) -> CGFloat {
        CGFloat(CapsuleSession.largeurCoupee(t, borne: Double(borne)) { x in
            Double(texte(x.uppercased(), Police.manrope(.heavy), Mesure.tCap, .caption) + 0.84 * CGFloat(x.count))
        })
    }
    /// Un temps en Plex Mono : chiffres de même chasse, on mesure le gabarit (« 88:88 », « 8:88:88 »).
    private func temps(heures: Bool, _ c: CGFloat, _ style: Font.TextStyle, _ g: Font.Weight) -> CGFloat {
        texte(heures ? "8:88:88" : "88:88", Police.plex(g), c, style)
    }
    private var tardive: Bool { Date.now.timeIntervalSince(session.debut) > 50 * 60 }

    private var largeurSession: CGFloat {
        let tete = 6 + 4 + etiquette("Session", max: 140)
        return 8 + 12 + max(tete, temps(heures: tardive, Mesure.tVal, .title2, .bold))
    }

    private func largeur(_ m: Minuteur) -> CGFloat {
        let etat = session.minuteurs[m.id] ?? EtatMinuteur()
        let nom = m.court ?? Libelle.court(m.libelle)
        let borne: CGFloat = classe == .regular ? 150 : 96
        let tete: CGFloat
        if session.estEchu(m.id, aide: aide) {
            tete = etiquette("△ " + nom, max: 140)
        } else if etat.enMarche, conduite != nil {
            tete = etiquette(nom, max: borne)
        } else if etat.enMarche {
            let t = (etat.cycles > 0 ? "\(etat.cycles + 1)\u{00A0}· " : "") + nom + (m.nature == .cycle ? " dans" : "")
            tete = CGFloat(CapsuleSession.largeurCoupee(t, borne: 140) { Double(texte($0, Police.manrope(.semibold), Mesure.tMeta, .caption)) })
        } else {
            tete = etiquette("▸ " + nom, max: borne)
        }
        let heures = m.nature == .cycle ? m.secondes >= 3600 : tardive
        return max(96, 20 + max(tete, temps(heures: heures, Mesure.tStepL, .title3, .bold)))
    }

    private func largeur(_ c: Compteur) -> CGFloat {
        let n = "\(session.compteurs[c.id] ?? c.depart)"
        // Les chiffres réellement affichés (Plex Mono : même chasse) ; la rangée est recalculée quand la valeur change.
        let chiffres = texte(String(repeating: "8", count: n.count), Police.plex(.bold), Mesure.tStepL, .title3)
        let nom = CGFloat(CapsuleSession.largeurCoupee(c.court ?? Libelle.parties(c.libelle).nom, borne: classe == .regular ? 120 : 72) {
            Double(texte($0, Police.manrope(.semibold), Mesure.tMeta, .caption))
        })
        return max(96, 20 + chiffres + 8 + nom)
    }

    private func largeurPlus(_ n: Int) -> CGFloat {
        max(44, 20 + texte("+\(n)", Police.plex(.bold), Mesure.tStepL, .title3))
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
private func etiquetteSeg(_ t: String, _ couleur: Color, max: CGFloat = 140) -> some View {
    Text(t).font(.ui(Mesure.tCap, .heavy, relativeTo: .caption)).textCase(.uppercase).tracking(0.84)
        .foregroundStyle(couleur).lineLimit(2).multilineTextAlignment(.leading)
        .modifier(BorneLargeur(max: max))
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
        // La largeur que le texte prend vraiment une fois passé à la ligne (« Chocs / délivrés » ≈ 50 pt), pas la borne :
        // sinon la tuile gardait 72 pt et « Chocs délivrés » partait dans le « +n » de l'ACR (capture iPhone).
        let s = v.sizeThatFits(ProposedViewSize(width: w, height: nil))
        return CGSize(width: Swift.min(w, s.width), height: s.height)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: bounds.origin, anchor: .topLeading,
                              proposal: ProposedViewSize(width: bounds.width, height: bounds.height))
    }
}

/// « ● SESSION 00:01 » : la durée de la session (le vert du système nominal, A1314 — un point ET un mot).
struct SegmentSession: View {
    let debut: Date
    /// Dans la capsule du téléphone : un toucher ouvre la Conduite (A916).
    var ouvrir: (() -> Void)? = nil
    @State private var appui = false
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Circle().fill(Color.Contrat.ok).frame(width: 6, height: 6)
                etiquetteSeg("Session", Color.Contrat.ok)
            }
            TimelineView(.periodic(from: debut, by: 1)) { ctx in
                Text(mmss(ctx.date.timeIntervalSince(debut))).temps()
                    .font(.mono(Mesure.tVal, .bold, relativeTo: .title2))
                    .foregroundStyle(Color.Contrat.ink)
            }
        }
        .padding(.leading, 8).padding(.trailing, 12)
        .frame(minHeight: 52)
        .overlay(alignment: .trailing) { Rectangle().fill(Color.Contrat.line).frame(width: 1).padding(.vertical, 6) }
        .contentShape(.rect)
        .onTapGesture { ouvrir?() }
        // Un toucher lent ouvre aussi la Conduite ; sans porte (iPad en trois colonnes), rien ne s'enfonce.
        .onLongPressGesture(minimumDuration: 0.5, perform: { ouvrir?() }, onPressingChanged: { appui = $0 && ouvrir != nil })
        .modifier(EtatAppui(appui: appui, echelle: 0.98))
        .modifier(PorteConduite(ouvrir: ouvrir, debut: debut))
    }
}

/// Le segment Session, dans la capsule du téléphone, est la porte de la Conduite pour VoiceOver : il garde le libellé
/// de l'ancien chevron, « Ouvrir la Conduite » (les essais et les captures le retrouvent), la durée en valeur.
private struct PorteConduite: ViewModifier {
    let ouvrir: (() -> Void)?
    let debut: Date
    func body(content: Content) -> some View {
        if let ouvrir {
            content.accessibilityElement(children: .ignore)
                .accessibilityLabel("Ouvrir la Conduite")
                .accessibilityValue("Session " + mmss(Date.now.timeIntervalSince(debut)))
                .accessibilityAddTraits(.isButton)
                .accessibilityAction { ouvrir() }
        } else {
            content.accessibilityElement(children: .combine)
        }
    }
}

struct TuileMinuteur: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let aide: Aide
    let session: Session
    let minuteur: Minuteur
    /// Dans la capsule (A916) : un minuteur prêt se lance, tout le reste ouvre la Conduite, et « RACS » n'y est pas.
    var ouvrir: (() -> Void)? = nil
    @State private var menu = false
    @State private var appui = false
    /// iPad, Mac : la borne haute de la PWA (150 px) — à 96, « Rééval. / adrén. » passait sur deux lignes avec la place
    /// d'une (essai iPad). Le téléphone garde 96 (A970).
    @Environment(\.horizontalSizeClass) private var classe

    var body: some View {
        let etat = session.minuteurs[minuteur.id] ?? EtatMinuteur()
        let echu = session.estEchu(minuteur.id, aide: aide)
        let alarme = echu && !etat.vu
        // `tmShort` : le nom court de l'auteur, sinon abrégé d'office (`autoShort`, 14 caractères) — « Réévaluation après
        // adrénaline » prenait deux lignes de 96 pt et chassait le compteur « Adrénaline IM » (essai iPhone, 402 pt).
        let nom = minuteur.court ?? Libelle.court(minuteur.libelle)
        // Seul le temps se redessine au rythme de l'horloge : le menu de la tuile (« Remettre à zéro »), posé hors de la
        // `TimelineView`, n'est plus refait quatre fois par seconde — il se fermait aussitôt ouvert (essai sur iPad).
        VStack(alignment: .leading, spacing: 2) {
            if echu {
                // Comme `#cbTimers` (`segOf`, A1152) : « △ » et le NOM COURT du minuteur, qui dit quel geste est échu.
                // L'action d'échéance (« Adrénaline 1 mg IV — relancer… ») se coupait en « … » ; elle reste dans la
                // Conduite et l'annonce.
                etiquetteSeg("△ " + nom, Color.Contrat.crit)
            } else if etat.enMarche, ouvrir != nil {
                // Dans la capsule, le nom seul (`#cbTimers` : « CYCLE RCP 01:58 », 96 px) : « 2 · Cycle RCP dans »
                // chassait le compteur « Chocs délivrés » dans le « +n » (essai iPhone, ACR). Le n° de cycle et « dans »
                // restent dans la Conduite.
                etiquetteSeg(nom, Color.Contrat.ink, max: classe == .regular ? 150 : 96)
            } else if etat.enMarche {
                Text((etat.cycles > 0 ? "\(etat.cycles + 1)\u{00A0}· " : "") + nom + (minuteur.nature == .cycle ? " dans" : ""))
                    .font(.ui(Mesure.tMeta, .semibold, relativeTo: .caption)).foregroundStyle(Color.Contrat.ink)
                    .lineLimit(2).multilineTextAlignment(.leading).modifier(BorneLargeur(max: 140))
            } else {
                // Le minuteur prêt rétrécit avant qu'un compteur parte (A970, `rdy` 1) : son nom tient sur deux lignes de 96 pt.
                etiquetteSeg("▸ " + nom, Color.Contrat.ink, max: classe == .regular ? 150 : 96)
            }
            TimelineView(.periodic(from: session.debut, by: 0.25)) { ctx in
                VStack(alignment: .leading, spacing: 3) {
                    Text(affichage(ctx.date))
                        .font(.mono(Mesure.tStepL, etat.enMarche || echu ? .bold : .semibold, relativeTo: .title3))
                        .foregroundStyle(echu ? Color.Contrat.crit : (etat.enMarche ? Color.Contrat.ink : Color.Contrat.ink2))
                        .contentTransition(.numericText())
                        .temps()
                    if etat.enMarche, minuteur.nature == .cycle, minuteur.secondes > 0,
                       let r = session.restant(minuteur.id, aide: aide, t: ctx.date) {
                        // La jauge du cycle : ce qui reste, à la largeur du segment.
                        Jauge(part: r / Double(minuteur.secondes), pas: 0.25, fond: Color.Contrat.ink2.opacity(0.25),
                              encre: Color.Contrat.ink2, hauteur: 3)
                    }
                }
            }
        }
        .padding(.horizontal, 10).padding(.vertical, 5)
        .frame(minWidth: 96, maxWidth: .infinity, minHeight: 52, alignment: .leading)
        .background(fond(etat, echu), in: .rect(cornerRadius: Mesure.r1))
        .overlay {
            if alarme {
                // `alarmPulse` : le bord bat (opacité 1 → 0,55) jusqu'à « Vu » ; fixe sous « Réduire les animations » (F11).
                BordAlarme(rayon: Mesure.r1)
            } else if !etat.enMarche && !echu {
                RoundedRectangle(cornerRadius: Mesure.r1).strokeBorder(Color.Contrat.lineStrong, lineWidth: 1)
            }
        }
        .contentShape(.rect)
        // Maintenir ouvre les actions de la tuile. Pas de `contextMenu` : sur iPad il ne s'ouvrait jamais ici (essai
        // TestFlight) — l'écran de session se redessine plusieurs fois par seconde et l'aperçu du menu était annulé.
        // L'appui long pose un état, la feuille de choix tient d'un rendu à l'autre.
        .onTapGesture {
            if let ouvrir, etat.enMarche || echu { ouvrir() } else { basculer(etat) }
        }
        .onLongPressGesture(minimumDuration: 0.5, perform: { menu = true }, onPressingChanged: { appui = $0 })
        .modifier(EtatAppui(appui: appui))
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
        .accessibilityHint(ouvrir != nil && (etat.enMarche || echu) ? "Touchez pour ouvrir la Conduite"
                           : (etat.enMarche ? "Touchez pour mettre en pause" : "Touchez pour démarrer"))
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
            .buttonStyle(.appui(0.98))
            .accessibilityHint("L’échéance est vue : l’alarme se tait")
        }
        if let arret = minuteur.arret, etat.enMarche, ouvrir == nil {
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

/// Un bouton qui ne part qu'après 0,8 s d'appui, et le dit : il se remplit de gauche à droite pendant l'appui (`holdfill`),
/// se vide en 120 ms au relâcher, et un toucher trop bref fait dire « maintenir » deux secondes (A1182, audit F10).
struct BoutonMaintenu: View {
    let titre: String
    /// Dans la carte du cycle : un bouton blanc bordé de 56 pt (« RACS » de la PWA) ; dans la capsule, la tuile verte.
    var plein = false
    let action: () -> Void
    @State private var rempli: CGFloat = 0
    @State private var debutAppui: Date?
    @State private var bref = false
    @State private var brefJeton = 0

    var body: some View {
        let rayon = plein ? Mesure.r3 : Mesure.r1
        VStack(spacing: 0) {
            Text(titre)
                .font(.ui(plein ? Mesure.tStep : Mesure.tBody, .heavy, relativeTo: .headline))
            if bref {
                Text("maintenir").font(.ui(Mesure.tMeta, .semibold, relativeTo: .caption)).foregroundStyle(Color.Contrat.ink2)
                    .transition(.opacity)
            }
        }
        .foregroundStyle(plein ? Color.Contrat.ink : Color.Contrat.ok)
        .frame(minWidth: plein ? 96 : 72, minHeight: plein ? 56 : 52)
        .padding(.horizontal, 10)
        .background {
            ZStack(alignment: .leading) {
                plein ? Color.Contrat.work : Color.Contrat.okSoft
                GeometryReader { g in Color.Contrat.doneLine.frame(width: g.size.width * rempli) }
            }
            .clipShape(.rect(cornerRadius: rayon))
        }
        .overlay(RoundedRectangle(cornerRadius: rayon)
            .strokeBorder(plein ? Color.Contrat.ctlLine : Color.Contrat.doneLine, lineWidth: 1))
        // L'action part de la même horloge que la jauge, quand elle est pleine : le geste du système comptait ses 0,8 s
        // avant que l'appui soit signalé, et « RACS » agissait aux trois quarts de la jauge (essai iPhone).
        .onLongPressGesture(minimumDuration: 60) {} onPressingChanged: { p in
            if p {
                let debut = Date.now
                debutAppui = debut
                withAnimation(.linear(duration: 0.8)) { rempli = 1 }
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(800))
                    guard debutAppui == debut else { return }
                    debutAppui = nil
                    Retour.jouer(.succes)
                    action()
                    withAnimation(Mouvement.court) { rempli = 0 }
                }
            } else {
                if let d = debutAppui, Date.now.timeIntervalSince(d) < 0.75 { dire() }
                debutAppui = nil
                withAnimation(Mouvement.court) { rempli = 0 }
            }
        }
        // Un seul bouton « RACS » pour VoiceOver et les essais, même quand « maintenir » s'affiche.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(titre)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("Maintenez pour confirmer")
        .accessibilityAction { action() }
    }

    private func dire() {
        brefJeton += 1
        let j = brefJeton
        withAnimation(Mouvement.moyen) { bref = true }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(2))
            if brefJeton == j { withAnimation(Mouvement.moyen) { bref = false } }
        }
    }
}

/// Un compteur : le compte en chiffres, son nom à côté ; un toucher ajoute un pas, le menu en retire un.
struct TuileCompteur: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let aide: Aide
    let session: Session
    let compteur: Compteur
    /// Dans la capsule (A916) : un toucher ouvre la Conduite, où le geste se compte — jamais un « +1 » d'effleurement.
    var ouvrir: (() -> Void)? = nil
    @State private var menu = false
    @State private var appui = false
    @Environment(\.horizontalSizeClass) private var classe

    var body: some View {
            HStack(spacing: 8) {
                Text("\(session.compteurs[compteur.id] ?? compteur.depart)")
                    .font(.mono(Mesure.tStepL, .bold, relativeTo: .title3))
                    .foregroundStyle(Color.Contrat.ink)
                    .contentTransition(.numericText())
                    .animation(Mouvement.moyen, value: session.compteurs[compteur.id])
                // 12/600 sur deux lignes au plus, 72 pt : « Adrénaline IM » passe sur deux lignes comme dans la PWA
                // (116 px la tuile entière à 402 pt) au lieu de rester sur une et de faire partir le compteur.
                Text(compteur.court ?? Libelle.parties(compteur.libelle).nom)
                    .font(.ui(Mesure.tMeta, .semibold, relativeTo: .caption))
                    .foregroundStyle(Color.Contrat.ink)
                    .lineLimit(2).multilineTextAlignment(.leading)
                    .modifier(BorneLargeur(max: classe == .regular ? 120 : 72))
            }
            .padding(.horizontal, 10)
            .frame(minWidth: 96, maxWidth: .infinity, minHeight: 52, alignment: .leading)
            .background(Color.Contrat.ink.opacity(0.06), in: .rect(cornerRadius: Mesure.r1))
            .contentShape(.rect)
        // Un toucher ajoute un pas ; maintenir ouvre « Retirer » (même raison que la tuile du minuteur : pas de
        // `contextMenu`, annulé par les rendus de la session sur iPad).
        .onTapGesture {
            if let ouvrir { ouvrir() } else { bibliotheque.modifier(aide) { $0.incrementer(compteur.id, aide: aide, t: .now) } }
        }
        .onLongPressGesture(minimumDuration: 0.5, perform: { menu = true }, onPressingChanged: { appui = $0 })
        .modifier(EtatAppui(appui: appui))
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
        .accessibilityAction {
            if let ouvrir { ouvrir() } else { bibliotheque.modifier(aide) { $0.incrementer(compteur.id, aide: aide, t: .now) } }
        }
        .accessibilityAction(named: "Ajouter \(compteur.pas)") { bibliotheque.modifier(aide) { $0.incrementer(compteur.id, aide: aide, t: .now) } }
        .accessibilityAction(named: "Retirer \(compteur.pas)") { bibliotheque.modifier(aide) { $0.decrementer(compteur.id, aide: aide) } }
        .accessibilityLabel("\(compteur.libelle) : \(session.compteurs[compteur.id] ?? compteur.depart)")
        .accessibilityHint(ouvrir == nil ? "Touchez pour ajouter \(compteur.pas)" : "Touchez pour ouvrir la Conduite")
    }
}


/// L'état d'appui d'une tuile de la capsule (`:active`, .98) : elle n'est pas un bouton (un toucher et un appui long),
/// l'appui est donc lu sur son appui long (audit F3) ; sans enfoncement sous « Réduire les animations ».
struct EtatAppui: ViewModifier {
    let appui: Bool
    var echelle: CGFloat = 0.98
    @Environment(\.accessibilityReduceMotion) private var calme
    func body(content: Content) -> some View {
        content
            .brightness(appui ? -0.07 : 0)
            .scaleEffect(appui && !calme ? echelle : 1)
            .animation(Mouvement.court, value: appui)
    }
}


/// Le bord d'une tuile échue qui bat (`alarmPulse`, 1 → 0,55), tant qu'elle n'est pas vue ; fixe sous « Réduire les
/// animations ».
struct BordAlarme: View {
    let rayon: CGFloat
    @Environment(\.accessibilityReduceMotion) private var calme
    var body: some View {
        let bord = RoundedRectangle(cornerRadius: rayon).strokeBorder(Color.Contrat.critLine, lineWidth: 2)
        if calme { bord } else {
            bord.phaseAnimator([1.0, 0.55]) { v, o in v.opacity(o) } animation: { _ in .easeInOut(duration: 0.6) }
        }
    }
}


/// La jauge d'un cycle, interpolée entre deux battements d'horloge (audit F8) : elle descend d'un trait continu, et la
/// remise à zéro d'un cycle neuf se fait d'un coup, sans remonter en glissant.
struct Jauge: View {
    let part: Double
    let pas: Double
    let fond: Color
    let encre: Color
    let hauteur: CGFloat
    @State private var montre: Double = -1

    var body: some View {
        let p = max(0, min(1, part))
        GeometryReader { g in
            Capsule().fill(fond)
                .overlay(alignment: .leading) {
                    Capsule().fill(encre).frame(width: g.size.width * (montre < 0 ? p : montre))
                }
        }
        .frame(height: hauteur)
        .onAppear { montre = p }
        .onChange(of: p) { avant, apres in
            if apres > avant + 0.02 {
                var t = Transaction(); t.disablesAnimations = true
                withTransaction(t) { montre = apres }
            } else {
                withAnimation(.linear(duration: pas)) { montre = apres }
            }
        }
    }
}

/// LE RETOUR HAPTIQUE D'UN GESTE QUI PEUT RETIRER SA VUE (essai iPad du 30/12 : plantage en maintenant « RACS »,
/// `EXC_BAD_ACCESS` dans `FeedbackGenerator` de SwiftUI). `.sensoryFeedback` joue APRÈS le changement de sa valeur, donc
/// pour une vue que l'action vient peut-être de retirer (le bloc qui avance, la carte de revue finie). Le retour part
/// ici, par UIKit, AVANT l'action. Cause établie : 75 appuis sur 75 sans plantage sur iPad après ce
/// changement, contre un plantage dans chacune des 3 séries d'avant.
@MainActor
enum Retour {
    enum Sorte { case succes, alerte, selection, plus }
    static func jouer(_ s: Sorte) {
        #if os(iOS)
        switch s {
        case .succes: UINotificationFeedbackGenerator().notificationOccurred(.success)
        case .alerte: UINotificationFeedbackGenerator().notificationOccurred(.warning)
        case .selection: UISelectionFeedbackGenerator().selectionChanged()
        case .plus: UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        }
        #endif
    }
}
