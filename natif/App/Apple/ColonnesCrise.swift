import SwiftUI
import AidesBibliotheque
import AidesModele
import AidesMoteur

/// La colonne de gauche du mode crise large (`#railTk`, « Parcours ») : le plan en arbre de la Liste, ICI peint ;
/// toucher un bloc ouvre son aperçu, sans rien cocher ni déplacer le parcours (A1207).
struct ColonneParcours: View {
    let aide: Aide
    /// nil avant la session (l'entrée d'une aide en trois colonnes) : le plan seul, « Aperçu — se déroule après le démarrage ».
    let session: Session?
    let toucher: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text("Parcours").font(.ui(Mesure.tBody, .bold)).foregroundStyle(Color.Contrat.ink)
                Spacer()
                Text("\(aide.blocs.filter { Plan(aide).numero($0.id) != nil }.count)").font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2)
            }
            // La tête à la hauteur de celle de la Conduite (44 pt, 14 pt du haut) : les deux colonnes commencent à la même
            // ligne (essai iPad).
            .frame(minHeight: 44)
            .padding(.horizontal, 18).padding(.top, 14).padding(.bottom, session == nil ? 0 : 4)
            if session == nil {
                Text("Aperçu — se déroule après le démarrage").font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                    .padding(.horizontal, 18).padding(.bottom, 8)
            }
            ListeAide(aide: aide, plan: Plan(aide), session: session, toucher: toucher, compacte: true)
        }
        .background(Color.Contrat.amb)
        .overlay(alignment: .trailing) { Rectangle().fill(Color.Contrat.line).frame(width: 1) }
        // Une colonne étroite n'a pas la largeur du très grand texte (essai iPad : « RAC/S », « Reconna/issance ») :
        // on la borne comme la Conduite du téléphone. Le bloc du milieu, lui, suit la taille choisie.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }
}

/// La colonne de droite (`.rt-dock`, Conduite compacte, A1204) : le cycle, un geste par carte, le journal, les autres
/// minuteurs, « ＋ Minuteur », « ＋ Compteur » et les jalons — la même Conduite que le plein écran du téléphone.
struct ColonneConduite: View {
    let aide: Aide
    let session: Session
    /// « Plein écran » (A1204) : la seule porte des vues « Cartes · Frise » et de « Lecture seule » en trois colonnes,
    /// où la capsule n'a plus de chevron.
    let pleinEcran: () -> Void

    var body: some View {
        TimelineView(.periodic(from: session.debut, by: 0.5)) { ctx in
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    // La tête de la colonne porte le métronome (A1221) et « Plein écran » (A1204).
                    HStack(spacing: 8) {
                        Text("Conduite").font(.ui(Mesure.tBody, .bold)).foregroundStyle(Color.Contrat.ink)
                        Spacer(minLength: 0)
                        if let cy = Conduite.cycle(aide), let bpm = cy.metronome {
                            BoutonMetronome(minuteur: cy.id, bpm: bpm, actif: session.minuteurs[cy.id]?.enMarche == true, compact: true)
                        }
                        Button(action: pleinEcran) {
                            // Le mot s'il tient, sinon l'icône seule (le nom reste pour VoiceOver).
                            ViewThatFits(in: .horizontal) {
                                Label("Plein écran", systemImage: "arrow.up.left.and.arrow.down.right")
                                    .lineLimit(1).fixedSize().padding(.horizontal, 4)
                                Label("Plein écran", systemImage: "arrow.up.left.and.arrow.down.right")
                                    .labelStyle(.iconOnly).padding(.horizontal, 4)
                            }
                            .frame(minHeight: 44).contentShape(.rect)   // U41 : 44 pt en mode crise
                        }
                        .buttonStyle(.pwaContour).controlSize(.small)
                    }
                    .padding(.horizontal, 4)
                    if let cy = Conduite.cycle(aide) {
                        CarteCycle(aide: aide, session: session, minuteur: cy, maintenant: ctx.date)
                    }
                    // Un geste par ligne, pleine largeur (`.gst` de la colonne) : en grille, « CHOCS DÉLIVRÉS » se coupait.
                    ForEach(aide.compteurs) { c in
                        RangeeGeste(aide: aide, session: session, compteur: c, maintenant: ctx.date, enLigne: true)
                    }
                    JournalConduite(aide: aide, session: session, compact: true)
                    ConduiteSuite(aide: aide, session: session)
                }
                .padding(14)
            }
        }
        .background(Color.Contrat.amb)
        .overlay(alignment: .leading) { Rectangle().fill(Color.Contrat.line).frame(width: 1) }
        // Une colonne étroite n'a pas la largeur du très grand texte (essai iPad : « RAC/S », « Reconna/issance ») :
        // on la borne comme la Conduite du téléphone. Le bloc du milieu, lui, suit la taille choisie.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }
}


/// La colonne de droite de l'entrée d'une aide en trois colonnes (PWA, `.sv-rail` avant la session) : « Prêts pour la
/// session » — le chrono de session, qui part au démarrage, puis chaque minuteur, à lancer — et les repères posologiques.
struct ColonnePrets: View {
    let aide: Aide

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                entete("Prêts pour la session", aide.minuteurs.count + 1)
                VStack(spacing: 0) {
                    ligne("Chrono de session", "au démarrage", "00:00")
                    ForEach(aide.minuteurs) { m in
                        Filet()
                        let nom = Libelle.parties(m.libelle).nom
                        ligne(m.nature == .cycle && m.boucle ? "\(nom.isEmpty ? m.libelle : nom)\u{00A0}· cyclique" : (nom.isEmpty ? m.libelle : nom),
                              "à lancer", m.secondes > 0 ? mmss(Double(m.secondes)) : "00:00")
                    }
                }
                .padding(.horizontal, Mesure.cardPad)
                .carte()
                let reperes = aide.items(role: .repere)
                if !reperes.isEmpty {
                    entete("Repères posologiques", reperes.count).padding(.top, 8)
                    Lignes(items: reperes)
                        .padding(.horizontal, Mesure.cardPad)
                        .carte()
                }
            }
            .padding(14)
        }
        .background(Color.Contrat.amb)
        .overlay(alignment: .leading) { Rectangle().fill(Color.Contrat.line).frame(width: 1) }
        // Une colonne étroite n'a pas la largeur du très grand texte (essai iPad : « RAC/S », « Reconna/issance ») :
        // on la borne comme la Conduite du téléphone. Le bloc du milieu, lui, suit la taille choisie.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }

    private func entete(_ t: String, _ n: Int) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(t).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
            Text("\(n)").font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2)
        }
        .padding(.horizontal, 4)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private func ligne(_ nom: String, _ quand: String, _ duree: String) -> some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text(nom).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink)
                Text(duree).font(.mono(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink2).temps()
            }
            Spacer(minLength: 8)
            Text(quand).font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
        }
        .padding(.vertical, 10)
        .accessibilityElement(children: .combine)
    }
}
