import SwiftUI
import AidesBibliotheque
import AidesModele
import AidesMoteur
#if os(iOS)
import UIKit
#endif

/// Un minuteur dans la Conduite : son nom, son temps, ce qu'un toucher fait (démarrer, mettre en pause). Maintenir ouvre
/// « Remettre à zéro ». Échu et pas encore vu, il passe aussi en tête de la Conduite, avec « Vu ».
struct TuileMinuteur: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let aide: Aide
    let session: Session
    let minuteur: Minuteur
    @Environment(\.lectureSeule) private var lecture
    @State private var menu = false
    @State private var appui = false
    @Environment(Nommage.self) private var nommage: Nommage?

    var body: some View {
        let etat = session.minuteurs[minuteur.id] ?? EtatMinuteur()
        let echu = session.estEchu(minuteur.id, aide: aide)
        let alarme = echu && !etat.vu
        let nom = minuteur.court ?? Libelle.court(minuteur.libelle)
        VStack(alignment: .leading, spacing: 8) {
            // Seul le temps se redessine au rythme de l'horloge : la feuille de choix de la tuile, posée hors de la
            // `TimelineView`, n'est plus refaite deux fois par seconde — elle se fermait aussitôt ouverte (essai sur iPad).
            // Le nom entier d'abord, sur toute la largeur de la tuile : à côté du bouton il se coupait (« Adrén. dose da… », iPad).
            VStack(alignment: .leading, spacing: 2) {
                Text((echu ? "△ " : "") + (etat.cycles > 0 ? "\(etat.cycles + 1)\u{00A0}· " : "") + nom + (etat.enMarche && minuteur.nature == .cycle && !minuteur.nommeParSaDuree ? " dans" : ""))
                    .font(.ui(Mesure.tBody, echu ? .semibold : .regular)).foregroundStyle(echu ? Color.Contrat.warnLine : Color.Contrat.ink2)
                    .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                HStack(alignment: .center, spacing: 8) {
                    TimelineView(.periodic(from: session.debut, by: 0.5)) { ctx in
                        Text(affichage(ctx.date))
                            .font(.mono(Mesure.tVal, .bold)).temps()
                            .foregroundStyle(echu ? Color.Contrat.warnLine : etat.enMarche ? Color.Contrat.ink : Color.Contrat.ink2)
                            .contentTransition(.numericText())
                    }
                    Spacer(minLength: 0)
                    // En lecture seule rien ne se touche : aucun bouton n'est dessiné.
                    if !lecture {
                        Image(systemName: etat.enMarche ? "pause.fill" : "play.fill").font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(etat.enMarche ? Color.Contrat.ink : Color.Contrat.act)
                            .frame(width: 44, height: 44).background(Color.Contrat.amb2, in: .circle)
                            .accessibilityHidden(true)
                    }
                }
            }
            .contentShape(.rect)
            .onTapGesture { if !lecture { Appui.surPlace(minuteur.id) { basculer(etat) } } }
            // Pas de `contextMenu` : sur iPad il ne s'ouvrait jamais ici (essai TestFlight).
            .onLongPressGesture(minimumDuration: 0.5, perform: { if !lecture { menu = true } }, onPressingChanged: { appui = $0 })
            .modifier(EtatAppui(appui: appui))
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(lecture ? [] : .isButton)
            .accessibilityHint(lecture ? "" : etat.enMarche ? "Touchez pour mettre en pause" : "Touchez pour démarrer")
            .accessibilityAction(named: "Remettre à zéro") { if !lecture { bibliotheque.modifier(aide) { $0.remettre(minuteur.id) } } }
            if let arret = minuteur.arret, etat.enMarche, !lecture {
                BoutonMaintenu(titre: arret) { bibliotheque.modifier(aide) { $0.arreterCycle(minuteur.id, aide: aide, t: .now) } }
            }
        }
        .padding(.leading, 16).padding(.trailing, 12).padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .carte(bord: alarme ? Color.Contrat.warnLine : .clear, epaisseur: 2)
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
                Button("Nommer…", systemImage: "pencil") { nommage?.demander(minuteur.id, minuteur.libelle) }
                Button("Retirer ce minuteur", systemImage: "xmark", role: .destructive) {
                    bibliotheque.modifier(aide) { $0.retirerAdHoc(minuteur.id, t: .now) }
                }.tint(Color.Contrat.crit)
            }
            Button("Annuler", role: .cancel) {}
        }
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
    /// À la hauteur des autres boutons (52 pt) ; sinon, serré, dans une tuile de minuteur.
    var plein = false
    let action: () -> Void
    @State private var rempli: CGFloat = 0
    @State private var debutAppui: Date?
    @State private var bref = false
    @State private var brefJeton = 0

    var body: some View {
        VStack(spacing: 0) {
            Text(titre)
                .font(.ui(plein ? Mesure.tItem : Mesure.tBody, .semibold)).lineLimit(1)
            if bref {
                Text("maintenir").font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2)
                    .transition(.opacity)
            }
        }
        .foregroundStyle(Color.Contrat.ink)
        .frame(minWidth: plein ? 96 : 72, minHeight: plein ? Mesure.btnH : Mesure.btnHS)
        .padding(.horizontal, 12)
        .background {
            ZStack(alignment: .leading) {
                Color.Contrat.work
                GeometryReader { g in Color.Contrat.doneLine.frame(width: g.size.width * rempli) }
            }
            .clipShape(.capsule)
        }
        .overlay(Capsule().strokeBorder(Color.Contrat.ctlLine, lineWidth: 1.5))
        .contentShape(.capsule)
        // L'action part de la même horloge que la jauge, quand elle est pleine : le geste du système comptait ses 0,8 s
        // avant que l'appui soit signalé, et « RACS » agissait aux trois quarts de la jauge (essai iPhone).
        // A2099 : un doigt ganté ou pressé glisse ; le système lâchait l'appui au-delà de 10 points, sans rien faire.
        .onLongPressGesture(minimumDuration: 60, maximumDistance: 44) {} onPressingChanged: { p in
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


/// La jauge d'un cycle, interpolée entre deux battements d'horloge (audit F8) : elle se remplit d'un trait continu, et un
/// cycle neuf la vide d'un coup, sans la faire reculer en glissant.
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
            if apres < avant - 0.02 {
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

/// « 2:00 », « 1:02:00 » au-delà de l'heure.
func mmss(_ s: TimeInterval) -> String {
    // Un temps relu d'un fichier abîmé (infini, démesuré) s'écrit borné : `Int` arrêterait l'app en pleine session.
    let t = s.isFinite ? Int(min(max(0, s), 359_999)) : 0
    let h = t / 3600, m = (t % 3600) / 60, sec = t % 60
    return h > 0 ? String(format: "%d:%02d:%02d", h, m, sec) : String(format: "%d:%02d", m, sec)
}
