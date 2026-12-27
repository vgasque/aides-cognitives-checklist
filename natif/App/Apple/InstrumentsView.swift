import SwiftUI
import AidesBibliotheque
import AidesModele
import AidesMoteur

/// Les instruments de la session, en verre au bas de l'écran : minuteurs et compteurs.
/// Un toucher lance ou met en pause ; « RACS » se MAINTIENT (A1181) — un geste qui arrête un
/// cycle de réanimation ne part pas sur un effleurement.
struct InstrumentsView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let aide: Aide
    let session: Session
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var classe
    private var large: Bool { classe == .regular }
    #else
    private let large = true
    #endif

    var body: some View {
        if !aide.minuteurs.isEmpty || !aide.compteurs.isEmpty {
            let tuiles = GlassEffectContainer(spacing: 10) {
                HStack(spacing: 10) {
                    ForEach(aide.minuteurs) { m in TuileMinuteur(aide: aide, session: session, minuteur: m) }
                    ForEach(aide.compteurs) { c in TuileCompteur(aide: aide, session: session, compteur: c) }
                }
                .padding(.horizontal)
                .padding(.vertical, 2)
            }
            // Deux instruments, ou un écran large : ils tiennent dans la largeur, leurs noms s'abrègent et le « ＋ » d'un
            // geste reste toujours visible. Au-delà, sur un téléphone, la rangée défile.
            if aide.minuteurs.count + aide.compteurs.count <= 2 || large {
                tuiles
            } else {
                ScrollView(.horizontal, showsIndicators: false) { tuiles }
            }
        }
    }
}

struct TuileMinuteur: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let aide: Aide
    let session: Session
    let minuteur: Minuteur
    @Environment(\.quaiSerre) private var serre

    var body: some View {
        let etat = session.minuteurs[minuteur.id] ?? EtatMinuteur()
        let echu = session.estEchu(minuteur.id, aide: aide)
        // Seul le temps se redessine au rythme de l'horloge : le menu de la tuile (« Remettre à zéro »), posé hors de la
        // `TimelineView`, n'est plus refait quatre fois par seconde — il se fermait aussitôt ouvert (essai sur iPad).
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Text(minuteur.court ?? minuteur.libelle).font(.caption.weight(.semibold)).lineLimit(1)
                if etat.cycles > 0 { Text("· cycle \(etat.cycles + 1)").font(.caption).foregroundStyle(.secondary) }
            }
            TimelineView(.periodic(from: .now, by: 0.25)) { ctx in
                Text(affichage(ctx.date))
                    .font((serre ? Font.title3 : .title2).monospacedDigit().weight(.bold))
                    .contentTransition(.numericText())
            }
            if echu, !minuteur.aEcheance.isEmpty {
                Label(minuteur.aEcheance, systemImage: "bell.fill").font(.caption.weight(.semibold)).lineLimit(2)
            }
        }
        .foregroundStyle(echu ? Color.red : Color.primary)
        .frame(minWidth: 96, maxWidth: .infinity, minHeight: serre ? 44 : 56, alignment: .leading)
        .padding(serre ? 8 : 12)
        .contentShape(.rect)
        .glassEffect(echu && !etat.vu ? .regular.tint(.red.opacity(0.3)).interactive() : .regular.interactive(), in: .rect(cornerRadius: 20))
        .onTapGesture { basculer(etat) }
        .contextMenu {
            Button("Remettre à zéro", systemImage: "arrow.counterclockwise") {
                bibliotheque.modifier(aide) { $0.remettre(minuteur.id) }
            }
            if let reprise = minuteur.reprise, !etat.enMarche, etat.arreteDepuis != nil {
                Button(reprise, systemImage: "play.fill") {
                    bibliotheque.modifier(aide) { $0.reprendreCycle(minuteur.id, aide: aide, t: .now) }
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityHint(etat.enMarche ? "Touchez pour mettre en pause" : "Touchez pour démarrer")
        if echu && !etat.vu {
            // Acquitter (`ack`) : l'échéance reste dite sur la tuile, seule l'annonce se tait (doctrine-js.md J48).
            Button {
                bibliotheque.modifier(aide) { $0.acquitter(minuteur.id) }
            } label: {
                Label("Vu", systemImage: "checkmark").font(.headline)
                    .frame(minWidth: 64, minHeight: serre ? 44 : 56)
            }
            .buttonStyle(.glassProminent)
            .tint(.red)
            .accessibilityHint("L’échéance est vue : l’alarme se tait")
        }
        if let arret = minuteur.arret, etat.enMarche {
            BoutonMaintenu(titre: arret) {
                bibliotheque.modifier(aide) { $0.arreterCycle(minuteur.id, aide: aide, t: .now) }
            }
        }
    }

    private func affichage(_ t: Date) -> String {
        if minuteur.nature == .cycle, let r = session.restant(minuteur.id, aide: aide, t: t) { return duree(r.rounded(.up)) }
        return duree(session.ecoule(minuteur.id, t: t))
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
    let action: () -> Void
    @State private var appui = false
    @Environment(\.quaiSerre) private var serre

    var body: some View {
        Text(titre)
            .font(.headline)
            .frame(minWidth: 88, minHeight: serre ? 44 : 56)
            .padding(.horizontal, 12)
            .glassEffect(.regular.tint(appui ? .green.opacity(0.5) : .green.opacity(0.2)).interactive(), in: .rect(cornerRadius: 20))
            .onLongPressGesture(minimumDuration: 0.8) {
                action()
            } onPressingChanged: { appui = $0 }
            .accessibilityAddTraits(.isButton)
            .accessibilityHint("Maintenez pour confirmer")
            .accessibilityAction { action() }
    }
}

struct TuileCompteur: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let aide: Aide
    let session: Session
    let compteur: Compteur
    @Environment(\.quaiSerre) private var serre

    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(compteur.court ?? compteur.libelle).font(.caption.weight(.semibold)).lineLimit(1)
                Text("\(session.compteurs[compteur.id] ?? compteur.depart)")
                    .font((serre ? Font.title3 : .title2).monospacedDigit().weight(.bold))
                    .contentTransition(.numericText())
            }
            Spacer(minLength: 0)
            Button("Ajouter \(compteur.pas)", systemImage: "plus") {
                bibliotheque.modifier(aide) { $0.incrementer(compteur.id, aide: aide, t: .now) }
            }
            .labelStyle(.iconOnly)
            .font(.title2.weight(.bold))
            .frame(width: 44, height: 44)
            .buttonStyle(.glassProminent)
            .buttonBorderShape(.circle)
        }
        .frame(minHeight: serre ? 44 : 56)
        .padding(serre ? 8 : 12)
        .glassEffect(.regular, in: .rect(cornerRadius: 20))
        .contextMenu {
            Button("Retirer \(compteur.pas)", systemImage: "minus") {
                bibliotheque.modifier(aide) { $0.decrementer(compteur.id, aide: aide) }
            }
        }
    }
}
